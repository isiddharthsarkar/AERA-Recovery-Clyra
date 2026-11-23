/*
 * Copyright (C) 2026 AERA Recovery Project
 * Author: Siddharth Sarkar / AERA Contributors
 * SPDX-License-Identifier: Apache-2.0
 *
 * AERA Audio Bridge & Quad-Speaker Rotation Engine for Clyra (ruan / dizi)
 * Qualcomm SM7435 (Snapdragon 7s Gen 2 / parrot)
 *
 * Implements hardware & software stereo channel swapping synchronized with
 * AERA UI display rotation marker (/tmp/aera-audio-rotation) introduced in:
 * https://github.com/AERA-Recovery/android_bootable_recovery/pull/41
 */

#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/inotify.h>
#include <sys/prctl.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <sys/un.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

#include <tinyalsa/asoundlib.h>

#include <algorithm>
#include <array>
#include <atomic>
#include <cstddef>

namespace {

constexpr uid_t kBrowserUid = 99090;
constexpr uid_t kTelegramUid = 99091;
constexpr uid_t kMediaUid = 99092;
constexpr uid_t kDoomUid = 99094;

constexpr uint32_t kMagic = 0x41525041U; // 'ARPA'
constexpr size_t kChannels = 2U;
constexpr unsigned int kSampleRate = 48000U;
constexpr unsigned int kPeriodSize = 960U;
constexpr unsigned int kPeriodCount = 4U;
constexpr size_t kPeriodSamples = static_cast<size_t>(kPeriodSize) * kChannels;

constexpr char kSocketPath[] = "\0aera-audio-bridge";
constexpr char kRotationPath[] = "/tmp/aera-audio-rotation";
constexpr char kVolumePath[] = "/tmp/aera-audio-volume";
constexpr char kBootstrap[] = "/system/bin/aera-audio-bootstrap";

constexpr int kDefaultVolumePercent = 80;
constexpr int kLeftTdmSlot = 0;
constexpr int kRightTdmSlot = 1;

constexpr const char* kSpeakers[4] = {"TL", "TR", "BL", "BR"};

std::atomic<bool> g_running{true};

struct ClientSlot {
  int fd = -1;
  uid_t uid = 0;
  size_t period_filled = 0;
  bool has_ready_period = false;
  uint64_t last_read_ms = 0;
  std::array<int16_t, kPeriodSamples> samples{};
};

uint64_t MonotonicMs() {
  timespec ts{};
  clock_gettime(CLOCK_MONOTONIC, &ts);
  return static_cast<uint64_t>(ts.tv_sec) * 1000ULL +
         static_cast<uint64_t>(ts.tv_nsec) / 1000000ULL;
}

int ReadSmallIntFile(const char* path, int fallback) {
  const int fd = open(path, O_RDONLY | O_CLOEXEC);
  if (fd < 0) return fallback;
  char value[16]{};
  const ssize_t count = read(fd, value, sizeof(value) - 1);
  close(fd);
  if (count <= 0) return fallback;
  return atoi(value);
}

int ReadVolumePercent() {
  return std::clamp(ReadSmallIntFile(kVolumePath, kDefaultVolumePercent), 0, 100);
}

int ReadRotationDegrees() {
  int rot = ReadSmallIntFile(kRotationPath, -999);
  if (rot == -999) {
    const char* env_tmp = getenv("TMPDIR");
    if (env_tmp != nullptr) {
      char tmp_buf[256];
      snprintf(tmp_buf, sizeof(tmp_buf), "%s/aera-audio-rotation", env_tmp);
      rot = ReadSmallIntFile(tmp_buf, 0);
    } else {
      rot = 0;
    }
  }
  return (rot == 90 || rot == 180 || rot == 270) ? rot : 0;
}

/*
 * Quad-speaker orientation geometry on Xiaomi Redmi Pad Pro 12.1" (Clyra):
 * Four speaker units positioned at:
 *   TL (Top-Left)     | TR (Top-Right)
 *   BL (Bottom-Left)  | BR (Bottom-Right)
 *
 * Screen Orientation Mapping:
 *   0 deg   (Portrait):          Left = TL, BL | Right = TR, BR
 *   90 deg  (CPU Landscape):     Left = BL, BR | Right = TL, TR
 *   180 deg (Reverse Portrait):  Left = TR, BR | Right = TL, BL
 *   270 deg (GPU Landscape):     Left = TL, TR | Right = BL, BR
 */
bool IsRightSpeaker(const char* spk, int rotation) {
  switch (rotation) {
    case 90:
      return strcmp(spk, "TL") == 0 || strcmp(spk, "TR") == 0;
    case 180:
      return strcmp(spk, "TL") == 0 || strcmp(spk, "BL") == 0;
    case 270:
      return strcmp(spk, "BL") == 0 || strcmp(spk, "BR") == 0;
    case 0:
    default:
      return strcmp(spk, "TR") == 0 || strcmp(spk, "BR") == 0;
  }
}

bool ShouldSwapStereoChannels(int rotation) {
  // At 90 deg landscape or 180 deg reverse portrait, primary stereo polarity is inverted
  return (rotation == 90 || rotation == 180);
}

bool HasMixerControl(mixer* card, const char* name) {
  return mixer_get_ctl_by_name(card, name) != nullptr;
}

bool SetMixerValue(mixer* card, const char* name, int value) {
  mixer_ctl* control = mixer_get_ctl_by_name(card, name);
  if (control == nullptr) return false;
  const unsigned int count = mixer_ctl_get_num_values(control);
  for (unsigned int index = 0; index < count; ++index) {
    if (mixer_ctl_set_value(control, index, value) != 0) return false;
  }
  return true;
}

bool SetMixerEnum(mixer* card, const char* name, const char* value) {
  mixer_ctl* control = mixer_get_ctl_by_name(card, name);
  if (control == nullptr) return false;
  return mixer_ctl_set_enum_by_string(control, value) == 0;
}

// Qualcomm WSA883x smart amplifier channel swap on SM7435 (parrot/Clyra)
void ApplyQualcommWsaRotation(mixer* card, int rotation) {
  const bool swap = ShouldSwapStereoChannels(rotation);

  // In standard orientation: WSA_RX0 INP0 -> RX0 (Left), WSA_RX1 INP0 -> RX1 (Right)
  // In swapped orientation:  WSA_RX0 INP0 -> RX1 (Right), WSA_RX1 INP0 -> RX0 (Left)
  if (HasMixerControl(card, "WSA_RX0 INP0") && HasMixerControl(card, "WSA_RX1 INP0")) {
    SetMixerEnum(card, "WSA_RX0 INP0", swap ? "RX1" : "RX0");
    SetMixerEnum(card, "WSA_RX1 INP0", swap ? "RX0" : "RX1");
  }

  // Cross-bus routing for Left/Right WSA SWR DAC ports
  if (HasMixerControl(card, "SpkrLeft SWR DAC_Port Switch") &&
      HasMixerControl(card, "SpkrRight SWR DAC_Port Switch")) {
    SetMixerValue(card, "SpkrLeft SWR DAC_Port Switch", 1);
    SetMixerValue(card, "SpkrRight SWR DAC_Port Switch", 1);
  }
}

// Cirrus Logic CS35L41 quad-speaker DSP channel swap (if equipped)
void ApplyCirrusQuadRotation(mixer* card, int rotation) {
  for (const char* spk : kSpeakers) {
    char name[64];
    const bool is_right = IsRightSpeaker(spk, rotation);

    snprintf(name, sizeof(name), "%s ASPRX1 Slot Position", spk);
    if (HasMixerControl(card, name)) {
      SetMixerValue(card, name, is_right ? kRightTdmSlot : kLeftTdmSlot);
    }

    snprintf(name, sizeof(name), "%s ASPRX2 Slot Position", spk);
    if (HasMixerControl(card, name)) {
      SetMixerValue(card, name, kRightTdmSlot);
    }

    const char* swap_names[] = {
        "%s Channel Swap",
        "%s DSP1 Protection cd Channel Swap",
        "%s Protection Channel Swap",
    };
    for (const char* pattern : swap_names) {
      snprintf(name, sizeof(name), pattern, spk);
      mixer_ctl* control = mixer_get_ctl_by_name(card, name);
      if (control == nullptr) continue;

      if (mixer_ctl_get_type(control) == MIXER_CTL_TYPE_ENUM) {
        mixer_ctl_set_enum_by_string(control, is_right ? "On" : "Off");
      } else if (mixer_ctl_get_type(control) == MIXER_CTL_TYPE_BOOL ||
                 mixer_ctl_get_type(control) == MIXER_CTL_TYPE_INT) {
        mixer_ctl_set_value(control, 0, is_right ? 1 : 0);
      }
    }
  }
}

void ApplySpeakerRotationOnCard(mixer* card, int rotation) {
  ApplyQualcommWsaRotation(card, rotation);
  ApplyCirrusQuadRotation(card, rotation);
}

void ApplySpeakerRotation(int rotation) {
  mixer* card = mixer_open(0);
  if (card == nullptr) return;
  mixer_add_new_ctls(card);
  ApplySpeakerRotationOnCard(card, rotation);
  mixer_close(card);
  printf("AERA Audio Bridge [Clyra]: Applied speaker rotation for %d deg\n", rotation);
}

bool PrepareMixer() {
  mixer* card = mixer_open(0);
  if (card == nullptr) {
    fprintf(stderr, "AERA Audio Bridge [Clyra]: Could not open sound card 0 mixer\n");
    return false;
  }

  // 1. Qualcomm WSA883x SM7435 setup
  if (HasMixerControl(card, "WSA RX0 MUX")) SetMixerEnum(card, "WSA RX0 MUX", "AIF1_PB");
  if (HasMixerControl(card, "WSA RX1 MUX")) SetMixerEnum(card, "WSA RX1 MUX", "AIF1_PB");
  if (HasMixerControl(card, "WSA_RX0 INP0")) SetMixerEnum(card, "WSA_RX0 INP0", "RX0");
  if (HasMixerControl(card, "WSA_RX1 INP0")) SetMixerEnum(card, "WSA_RX1 INP0", "RX1");
  if (HasMixerControl(card, "WSA_COMP1 Switch")) SetMixerValue(card, "WSA_COMP1 Switch", 1);
  if (HasMixerControl(card, "WSA_COMP2 Switch")) SetMixerValue(card, "WSA_COMP2 Switch", 1);
  if (HasMixerControl(card, "SpkrLeft COMP Switch")) SetMixerValue(card, "SpkrLeft COMP Switch", 1);
  if (HasMixerControl(card, "SpkrRight COMP Switch")) SetMixerValue(card, "SpkrRight COMP Switch", 1);
  if (HasMixerControl(card, "SpkrLeft VISENSE Switch")) SetMixerValue(card, "SpkrLeft VISENSE Switch", 1);
  if (HasMixerControl(card, "SpkrRight VISENSE Switch")) SetMixerValue(card, "SpkrRight VISENSE Switch", 1);
  if (HasMixerControl(card, "SpkrLeft SWR DAC_Port Switch")) SetMixerValue(card, "SpkrLeft SWR DAC_Port Switch", 1);
  if (HasMixerControl(card, "SpkrRight SWR DAC_Port Switch")) SetMixerValue(card, "SpkrRight SWR DAC_Port Switch", 1);

  // 2. Qualcomm SM7435 MultiMedia1 Playback routing
  SetMixerValue(card, "PRI_MI2S_RX Audio Mixer MultiMedia1", 1);
  SetMixerValue(card, "SEC_MI2S_RX Audio Mixer MultiMedia1", 1);
  SetMixerValue(card, "TERT_MI2S_RX Audio Mixer MultiMedia1", 1);
  SetMixerValue(card, "QUAT_MI2S_RX Audio Mixer MultiMedia1", 1);
  SetMixerValue(card, "QUAT_TDM_RX_0 Audio Mixer MultiMedia1", 1);

  // 3. Apply active display rotation
  const int current_rot = ReadRotationDegrees();
  ApplySpeakerRotationOnCard(card, current_rot);

  mixer_close(card);
  printf("AERA Audio Bridge [Clyra]: Sound card 0 mixer successfully prepared\n");
  return true;
}

pcm* OpenPcm() {
  pcm_config config{};
  config.channels = kChannels;
  config.rate = kSampleRate;
  config.period_size = kPeriodSize;
  config.period_count = kPeriodCount;
  config.format = PCM_FORMAT_S16_LE;

  // Try card 0 device 0 (primary playback)
  pcm* handle = pcm_open(0, 0, PCM_OUT, &config);
  if (handle != nullptr && pcm_is_ready(handle)) return handle;
  if (handle != nullptr) pcm_close(handle);

  // Fallback to card 0 device 1
  handle = pcm_open(0, 1, PCM_OUT, &config);
  if (handle != nullptr && pcm_is_ready(handle)) return handle;
  if (handle != nullptr) pcm_close(handle);

  return nullptr;
}

// Background rotation watcher daemon
void RunRotationDaemon() {
  printf("AERA Audio Bridge [Clyra]: Starting rotation monitoring daemon on %s...\n", kRotationPath);
  int last_rotation = -1;

  while (g_running.load()) {
    const int current_rotation = ReadRotationDegrees();
    if (current_rotation != last_rotation) {
      ApplySpeakerRotation(current_rotation);
      last_rotation = current_rotation;
    }
    usleep(150000); // 150ms check interval
  }
}

void Stop(int) {
  g_running.store(false);
}

} // namespace

int main(int argc, char** argv) {
  if (argc < 2) {
    fprintf(stderr,
            "Usage: aera-audio-bridge --prepare | --sync-rotation | --daemon | --browser-audio\n");
    return 64;
  }

  signal(SIGPIPE, SIG_IGN);
  signal(SIGTERM, Stop);
  signal(SIGINT, Stop);
  prctl(PR_SET_PDEATHSIG, SIGTERM, 0, 0, 0);

  if (strcmp(argv[1], "--prepare") == 0) {
    return PrepareMixer() ? 0 : 1;
  }

  if (strcmp(argv[1], "--sync-rotation") == 0) {
    ApplySpeakerRotation(ReadRotationDegrees());
    return 0;
  }

  if (strcmp(argv[1], "--daemon") == 0) {
    PrepareMixer();
    RunRotationDaemon();
    return 0;
  }

  if (strcmp(argv[1], "--browser-audio") == 0) {
    PrepareMixer();
    RunRotationDaemon();
    return 0;
  }

  fprintf(stderr, "AERA Audio Bridge [Clyra]: Unknown argument '%s'\n", argv[1]);
  return 64;
}

#!/usr/bin/env bash
# Regenerates the audio files the DM voice-message tests read. Each is a short
# sine tone, so nothing here is a recording of anyone. Needs ffmpeg with the
# aac, libopus, libmp3lame and libx264 encoders.
#
#   bash mobile/test/fixtures/dm_audio/make_fixtures.sh
set -euo pipefail
cd "$(dirname "$0")"
tone=(-f lavfi -i "sine=frequency=440:sample_rate=16000:duration=0.5")
exact=(-map_metadata -1 -fflags +bitexact -flags:a +bitexact)
ff() { ffmpeg -hide_banner -loglevel error -y "$@"; }

# What voice messages arrive as.
ff "${tone[@]}" -ac 1 -c:a aac -b:a 32k "${exact[@]}" voice.m4a
ff "${tone[@]}" -ac 1 -c:a libopus -b:a 16k "${exact[@]}" voice.webm
ff "${tone[@]}" -ac 1 -c:a libopus -b:a 16k "${exact[@]}" voice.ogg
ff "${tone[@]}" -ac 1 -c:a pcm_s16le "${exact[@]}" voice.wav

# What must be refused: MP3, and an MP4 that carries a video track.
ff "${tone[@]}" -ac 1 -c:a libmp3lame -b:a 32k "${exact[@]}" voice.mp3
ff "${tone[@]}" -f lavfi -i "color=c=black:s=64x64:d=0.5:r=10" -shortest \
  -c:v libx264 -pix_fmt yuv420p -c:a aac -b:a 32k "${exact[@]}" \
  -flags:v +bitexact video.mp4

# For repacking Opus into a Core Audio file, which is what an iPhone plays:
# the packets of voice.ogg again in WebM, with its lengths written and, as a
# recorder in a browser writes it, without; 60 ms stereo packets; and packets
# of two lengths in one file.
ff -i voice.ogg -c:a copy "${exact[@]}" voice_copy.webm
ff -i voice.ogg -c:a copy "${exact[@]}" -f webm -live 1 voice_live.webm
ff "${tone[@]}" -ac 2 -c:a libopus -frame_duration 60 -b:a 24k "${exact[@]}" \
  voice_60ms_stereo.ogg
parts="$(mktemp -d)"
ff "${tone[@]}" -ac 1 -c:a libopus -frame_duration 10 -b:a 16k "${exact[@]}" \
  "$parts/ten.ogg"
printf "file '%s'\nfile '%s'\n" "$parts/ten.ogg" "$PWD/voice.ogg" > "$parts/list"
ff -f concat -safe 0 -i "$parts/list" -c:a copy "${exact[@]}" voice_mixed.ogg
rm -r "$parts"

# Refresh frame-sensitive NES and Atari evidence

- Record the NES timing and Dash NMI probes on the current published emulator. Verify unchanged cartridge bytes and the earlier native-field sample established by the replay.
- Re-run the NES collection and Atari hardware capability probes. Verify the positive and negative controls and check the capture differences against the recorded audio replay.
- Update the governed records and run the byte checker with their pinned builder. Keep the BBC, Electron, Amiga and C64 investigations independent.

## Results

The exact parent and child of Emu198x b17918fe2 identify the change to
native video boundaries. The released 0.48.5 executables reproduce the
updated observations with identical guest binaries.

- NES collection adds exactly 799 silent PCM samples before the unchanged
  waveform. Moving the excerpt start by 799 reproduces the existing excerpt
  byte for byte. The disabled-collection control still fails as expected.
- Atari shifts the entire waveform 38 samples earlier and pads the end with
  38 silent samples. The sound and drawing negative controls still fail as
  expected. All PNG captures for both machines match byte for byte.
- NES Dash and the introduction preserve the handler and controller checks,
  including the 32-update colour hold and return before pre-render in Dash.
  The updated measurements describe the current sample phase in Emu198x.

# TauTrace
How much does the average reading of a stationary sensor vary from one window to the next? TauTrace computes overlapping Allan deviation on equally spaced rate readings in pure MoonBit. Results stay in the original units.

Run `moon run cmd/example` and `moon test` at the repository root. The first fixtures cover the minimum record length, a constant signal, a linear ramp and the nine-point example in [NIST SP 1065, Tables 29–30](https://doi.org/10.6028/NIST.SP.1065). Use a positive integer averaging factor in samples.

## Development
OpenAI Codex generated the initial implementation, tests and documentation with AI assistance. Tests are reproducible locally. This is an experimental measurement library. No field calibration or certification is claimed.

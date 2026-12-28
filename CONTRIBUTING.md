# Contributing to ProtonVPN Credentialless Client

## Development Workflow

1. **Fork the repository** and clone your fork locally.
2. **Create a new branch** for your feature or bug fix: `git checkout -b feature/foo`.
3. **Make your changes** following the existing code style and conventions.
4. **Run the test suite** to verify your changes: `bash tests/test.sh`.
5. **Commit your changes** with a clear message: `git commit -m "Add foo feature"`.
6. **Push to your fork** and submit a pull request.

## Running Tests

```bash
bash tests/test.sh
```

The test suite validates:
- Help flags (`-h`, `--help`)
- OpenVPN and WireGuard configuration generation
- Connect modes (generate+connect, connect only)
- Random server selection

## Code Conventions

- Use `bash` strict mode: `set -euo pipefail`
- Source library files from the `lib/` directory
- Follow the argument parsing pattern in `lib/cli.sh`
- Main script is `main.sh`, library files go in `lib/`

## Adding New Features

1. Add new functionality to the appropriate `lib/*.sh` file.
2. Update `main.sh` to wire up new arguments and modes.
3. Add test cases to `tests/test.sh`.
4. Ensure all existing tests still pass.

## Reporting Issues

- Check the [existing issues](https://github.com/allwinvar/protonvpn-credentialless/issues) first.
- Use the issue template when reporting new bugs.
- Include output from `bash tests/test.sh` when reporting test failures.
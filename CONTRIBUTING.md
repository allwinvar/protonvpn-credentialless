# Contributing to ProtonVPN Credentialless

Thank you for considering contributing! Here are the basic steps:

## Development Setup

1. **Fork the repository** and clone your fork locally
2. **Install dependencies** - The project uses bash scripts; ensure you have bash, grep, and other standard Unix tools
3. **Run the test suite** - Execute `./tests/test.sh` to verify existing functionality
4. **Make your changes** - Follow the existing code style and patterns
5. **Test your changes** - Ensure all tests pass with your modifications
6. **Submit a pull request** - Clearly describe the changes and their purpose

## Contribution Guidelines

- **Keep changes minimal** - Focus on specific issues or features
- **Maintain backward compatibility** - Ensure existing functionality isn't broken
- **Follow shell scripting best practices** - Use `set -uo pipefail`, handle errors gracefully
- **Document new features** - Update README.md if adding new functionality

## Report Issues

- Use the issue tracker for bug reports and feature requests
- Include detailed steps to reproduce bugs
- Specify your operating system and environment
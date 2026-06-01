# Project Structure

```
k3os-kernel/
├── .circleci/              # CircleCI pipeline config
├── .kiro/steering/         # AI steering rules
├── docs/                   # Documentation (PRD, technical, status)
├── tasks/                  # Implementation task tracking
├── fw-selector/            # Go tool: selects required firmware files based on kernel config
│   ├── main.go             # Entry point
│   ├── selector.go         # Core selection logic
│   ├── config.go           # Kernel config parser
│   ├── firmware.go         # Firmware file handling
│   ├── whence.go           # WHENCE file parser (linux-firmware manifest)
│   ├── platform.go         # Platform/arch detection
│   ├── makefile.go         # Makefile parser for firmware references
│   └── *_test.go           # Unit tests for each module
├── u-root-init/            # Go tool: boot validation init program (runs in QEMU)
│   ├── main.go             # Core kernel feature checks
│   ├── main_amd64.go       # x86_64-specific checks
│   ├── main_arm64.go       # ARM64-specific checks (RPi, Rockchip)
│   ├── main_generic.go     # Fallback for other arches
│   ├── main_linux.go       # Linux-specific syscall code
│   ├── stress.go           # Stress testing utilities
│   └── *_test.go           # Unit tests
├── overlay/                # Kernel build overlay (Debian packaging)
│   ├── debian/             # Base debian env
│   └── debian.k3os/        # K3OS-specific kernel config
│       ├── config/annotations  # THE kernel config source of truth
│       ├── control.d/      # Package control variables
│       └── rules.d/        # Per-arch build rules
├── files/                  # Helper scripts used inside Docker build
│   ├── configmod.sh        # Kernel config modification script
│   └── test_kernel.sh      # QEMU boot test runner
├── tmp/                    # Scratch/reference files (not shipped)
├── dist/                   # Build output directory (gitignored)
├── Dockerfile              # Multi-stage kernel build pipeline
├── kernel-config.sh        # Enter kernel config container
├── local-build.sh          # Local kernel build script
└── envvars                 # Shared build variables (sourced by scripts)
```

## Architecture Patterns

- **Multi-stage Dockerfile**: Each concern (source fetch, compile, test, output) is a separate stage
- **Separate Go modules**: `fw-selector` and `u-root-init` are independent Go modules with their own `go.mod`
- **Arch-specific files**: Use Go build tags and separate `_amd64.go` / `_arm64.go` files for platform code
- **Config as code**: Kernel configuration lives in `overlay/debian.k3os/config/annotations`, not generated `.config` files

## Conventions

- **Git branching**: Feature branches as `feature/[task-id]-[slug]`, main branch is `master`
- **Commits**: Conventional Commits format — `type(scope): description` (e.g., `fix(boot): resolve MMC symbols`)
- **Go formatting**: `gofumpt` (stricter than `gofmt`)
- **Linting**: `golangci-lint` with shadow detection, cognitive complexity checks
- **Pre-commit hooks**: Enforced via `.pre-commit-config.yaml` (shellcheck, yamllint, codespell, trailing whitespace)

# Tech Stack & Build System

## Languages

- **Go** — `fw-selector` (go 1.26) and `u-root-init` (go 1.22) tools
- **Bash** — build scripts, kernel config management
- **Dockerfile** — multi-stage build pipeline

## Key Tools

- **Docker** (BuildKit) — isolated build environment on Ubuntu "resolute"
- **u-root** — minimal initramfs generation for boot testing
- **QEMU** — multi-arch kernel boot validation (qemu-system-x86, qemu-system-arm)
- **golangci-lint** — Go linting (see `.golangci.yaml` for enabled linters)
- **gofumpt** — strict Go formatting
- **pre-commit** — hooks for shellcheck, yamllint, codespell, trailing whitespace
- **CircleCI** — CI/CD pipeline
- **go-semantic-release** — automated versioning and GitHub releases

## Common Commands

### Build the kernel (local)
```bash
./local-build.sh
```

### Edit kernel config
```bash
./kernel-config.sh edit
```

### Update kernel config (after upstream change)
```bash
./kernel-config.sh update
```

### Run Go linter (fw-selector)
```bash
cd fw-selector && GOOS=linux golangci-lint run ./...
```

### Run Go linter (u-root-init)
```bash
cd u-root-init && GOOS=linux golangci-lint run ./...
```

### Format Go code
```bash
gofumpt -w .
```

## Important Notes

- Go tools are in `/opt/homebrew/bin` on macOS dev machines
- `u-root-init` code targets Linux only — always set `GOOS=linux` when building/testing/linting on macOS
- The single source of truth for kernel configuration is `overlay/debian.k3os/config/annotations`
- Build parameters (kernel version, Ubuntu release) are defined in `.circleci/config.yml` and sourced via `envvars`

## CI Pipeline

- **Feature branches**: Build + test for both AMD64 and ARM64
- **master**: Triggers `go-semantic-release` to create a draft GitHub release
- **Tags**: Full build + artifact upload to GitHub release

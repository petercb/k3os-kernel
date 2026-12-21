# agent-annotation-workflow Specification

## Purpose

Defines the tooling, documentation and decision rules an agent uses to reconcile kernel config annotations after a kernel version upgrade.

## Requirements

### Requirement: Reference config retrieval
The system SHALL provide a script that downloads the Siderolabs `config-amd64` and `config-arm64` files from `github.com/siderolabs/pkgs` at a caller-specified git ref (branch, tag or commit SHA).

#### Scenario: Fetch at a ref
- **WHEN** the script is run with a valid git ref
- **THEN** `tmp/ref-config-amd64` and `tmp/ref-config-arm64` are written, and the fetched URLs and each file's kernel version header are printed

#### Scenario: Invalid ref
- **WHEN** the ref does not exist
- **THEN** the script exits non-zero with an HTTP error message and writes no reference files

#### Scenario: Missing argument
- **WHEN** the script is run without exactly one argument
- **THEN** it prints usage and exits non-zero

### Requirement: Siderolabs ref not persisted
The Siderolabs git ref SHALL NOT be stored in any repository config file; it SHALL be supplied as a script parameter, with the specific ref recorded only in the upgrade task instructions.

#### Scenario: No ref in config
- **WHEN** the repository config files are inspected after an upgrade
- **THEN** none contain a Siderolabs git ref

### Requirement: Hardware scope rules
When reconciling an option, the agent SHALL apply K3OS hardware scope: commodity x86-64 and ARM64 SBC hardware (Raspberry Pi 4/5, Rockchip) follows the reference config; enterprise, legacy and non-standard-userspace hardware is disabled; Kubernetes primitives and container networking are always enabled.

#### Scenario: Enterprise hardware option
- **WHEN** a new option enables an enterprise RAID controller driver
- **THEN** the annotation sets it to `n`

#### Scenario: Container networking option
- **WHEN** a new option is a Kubernetes primitive or container networking feature such as VXLAN or netfilter
- **THEN** the annotation sets it to `y`

#### Scenario: Unclear scope
- **WHEN** a new option has no reference entry and unclear scope
- **THEN** the reference config value is used and the option is flagged for human review

### Requirement: Documented agent workflow
The system SHALL document in `docs/agent-workflow.md` the steps (upgrade version, fetch reference configs, validate, reconcile annotations, iterate until validation passes) and the hardware scope rules.

#### Scenario: Workflow doc complete
- **WHEN** an agent reads `docs/agent-workflow.md`
- **THEN** it finds each workflow step with an example invocation and the hardware scope rules table

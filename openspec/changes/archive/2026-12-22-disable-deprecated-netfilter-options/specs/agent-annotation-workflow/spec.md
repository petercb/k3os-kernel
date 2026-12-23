# Spec Delta

## ADDED Requirements

### Requirement: Deprecated option handling
When reconciling options, the agent SHALL disable an enabled option that the kernel marks as deprecated, in its Kconfig prompt or with a boot notice, unless K3OS uses it, and SHALL add a `note` to its annotation stating that it is deprecated upstream and unused by K3OS. This is an exception to the rule that container networking options are always enabled: it applies only to netfilter options that Kubernetes and the supported container networking do not use.

#### Scenario: Unused deprecated option
- **WHEN** an enabled option is labelled deprecated by the kernel and nothing in K3OS uses it
- **THEN** the annotation sets it to `n` on both architectures with a note that it is deprecated upstream and unused

#### Scenario: Deprecation notice in the boot log
- **WHEN** the boot test log contains a deprecation notice for a built-in option
- **THEN** the agent identifies the option and applies this rule, and does not leave the notice unexplained

#### Scenario: Dependent symbols
- **WHEN** disabling an option leaves hidden symbols that only it selected, such as `NF_CT_PROTO_GRE`
- **THEN** the agent leaves them to the validator to rewrite and does not edit them by hand

### Requirement: Needed deprecated options flagged
An option that the kernel marks as deprecated but that K3OS still needs SHALL stay enabled and SHALL appear in the human review output with the reason it is needed and, when announced, the removal date.

#### Scenario: Deprecated option still needed
- **WHEN** an option is labelled deprecated but a K3OS workload depends on it
- **THEN** it stays enabled and appears in the human review output with the reason and the announced removal date

# Standalone Dolevi Development Bridge

Owner decision 2026-12-08: Bridge is an independent product, not a component of Dolevi Konsult. It should support multiple personal development and automation projects. Functional safety and reliability remain requirements; advanced external threat defense is deferred until public distribution is considered.

Recommended migration sequence: finish normal and injected pilots in the current repository, preserve verified release evidence, then establish a dedicated repository (proposed name `dolevi-development-bridge`). Preserve history and manuals. Separate Bridge source from target repository configuration. Existing hardcoded target remains for the current fixture pilots; general application tasks and multi-project configuration are not yet implemented. Repository visibility and migration details require owner confirmation before creation.

Activation candidate: `52d40ab00c6bfd3abbe66c24530efc31db92deab`. Only three temporary entry-point gates removed relative to RC1, apart from documentation. Existing approvals and checks retained. New revision requires regression and manifest verification before actual pilot. No remote pilot executed yet.

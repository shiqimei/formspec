# May this build go live?

A reviewer approval or an emergency waiver authorizes a release. A release
with authorization and passing checks may go live. A deployment freeze
forbids going live. The teams have not agreed on precedence if both policies
apply. Report the disagreement so the release manager can resolve it.

Each row lists everything the release manager can confirm for one build.

| Build | Reports |
| --- | --- |
| `unreviewed` | The checks passed. |
| `approved` | The checks passed and a reviewer approved the build. |
| `waived` | The checks passed and the release manager issued an emergency waiver. |
| `frozen` | A deployment freeze is in effect. |
| `collision` | Checks passed, the build has an emergency waiver, and a freeze is in effect. |

May each build go live? Keep authorization visible as an intermediate
decision. A missing report gives no evidence either way.

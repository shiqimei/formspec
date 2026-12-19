spec Release {
    description "Evaluate deployment permission for a single build. Preserve conflicts between authorization and a freeze for review."

    input reviewer_approval description "A reviewer approved this build."
    input emergency_waiver description "A release manager waived reviewer approval for this build."
    input checks_passed description "All required checks on this build passed."
    input deployment_freeze description "An active freeze prohibits deploying this build."

    rule reviewer_authorizes: reviewer_approval -> authorized | A reviewer approval authorizes a release.
    rule waiver_authorizes: emergency_waiver -> authorized | An emergency waiver authorizes a release.
    rule allow_release: authorized & checks_passed -> may_deploy | A release with authorization and passing checks may go live.
    rule freeze_blocks_release: deployment_freeze -> !may_deploy | A freeze forbids going live. Report disagreements to the release manager.

    ask may_deploy description "May the release manager deploy this build?"

    case unreviewed {
        description "Checks passed but there is no evidence of authorization."
        fact checks: checks_passed | Only the passing checks are confirmed.
        expect unknown
    }

    case approved {
        description "The normal review path succeeds."
        fact checks: checks_passed | The build passed its checks.
        fact review: reviewer_approval | A reviewer approved the build.
        expect supported
    }

    case waived {
        description "A waiver supplies the authorization for a passing build."
        fact checks: checks_passed | The build passed its checks.
        fact waiver: emergency_waiver | The release manager issued an emergency waiver.
        expect supported
    }

    case frozen {
        description "The freeze is the only confirmed report."
        fact freeze: deployment_freeze | A deployment freeze is in effect.
        expect opposed
    }

    case collision {
        description "A waived build passes its checks during a freeze."
        fact checks: checks_passed | The build passed its checks.
        fact waiver: emergency_waiver | The release manager issued an emergency waiver.
        fact freeze: deployment_freeze | A deployment freeze is in effect.
        expect conflict
    }
}

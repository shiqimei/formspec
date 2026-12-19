input reviewer_approval
input emergency_waiver
input checks_passed
input deployment_freeze

rule reviewer_authorizes: reviewer_approval -> authorized | A reviewer approval authorizes a release.
rule waiver_authorizes: emergency_waiver -> authorized | An emergency waiver authorizes a release.
rule allow_release: authorized & checks_passed -> may_deploy | A release with authorization and passing checks may go live.
rule freeze_blocks_release: deployment_freeze -> !may_deploy | A freeze forbids going live. Report disagreements to the release manager.

ask may_deploy

case unreviewed {
    fact checks: checks_passed | Only the passing checks are confirmed.
    expect unknown
}

case approved {
    fact checks: checks_passed | The build passed its checks.
    fact review: reviewer_approval | A reviewer approved the build.
    expect supported
}

case waived {
    fact checks: checks_passed | The build passed its checks.
    fact waiver: emergency_waiver | The release manager issued an emergency waiver.
    expect supported
}

case frozen {
    fact freeze: deployment_freeze | A deployment freeze is in effect.
    expect opposed
}

case collision {
    fact checks: checks_passed | The build passed its checks.
    fact waiver: emergency_waiver | The release manager issued an emergency waiver.
    fact freeze: deployment_freeze | A deployment freeze is in effect.
    expect conflict
}

# Phase 8 EC2 Console Bootstrap Marker Research

**Scope:** Official AWS, Ubuntu, and cloud-init documentation only. No AWS API calls, image inspection, provisioning, or tests were performed.

## Finding

EC2 console output is a plausible read-only channel for bootstrap markers, but documentation alone does not confirm that the exact Ubuntu 24.04 x86_64 image in the proposed launch path will expose cloud-init user-data output there.

AWS documents `GetConsoleOutput` as returning Linux console output and describes it as buffered output posted around instance state transitions, rather than a continuously updated log. AWS also says the latest serial output can be fetched during the lifecycle on Nitro instances. Its Ubuntu serial-console example uses `ttyS0` and a kernel command line containing `console=tty1 console=ttyS0`; the instructions are configuration guidance and do not establish the settings on a particular AMI. AWS's CLI example shows that Linux console output can include kernel arguments and cloud-init completion text, but that example is Amazon Linux, not Ubuntu 24.04. ([EC2 console output behavior](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/troubleshoot-unreachable-instance.html), [Ubuntu serial-console prerequisites](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/ec2-serial-console-prerequisites.html), [AWS `GetConsoleOutput` example](https://docs.aws.amazon.com/ec2/latest/devguide/example_ec2_GetConsoleOutput_section.html))

Cloud-init documents that commands run by cloud-init, including user and vendor scripts, have stdout and stderr captured. Its documented default routes both streams through `tee -a /var/log/cloud-init-output.log`, which writes the guest log and preserves stdout. This supports using short stdout markers, but the documentation does not guarantee that the guest's inherited stdout reaches EC2's retrievable console for every Ubuntu AMI configuration. The log file itself remains guest-local and is unavailable through the described read-only console-output path. ([cloud-init 24.1 command output and default](https://docs.cloud-init.io/en/24.1/development/logging.html), [Ubuntu cloud-init introduction](https://ubuntu.com/server/docs/explanation/intro-to/cloud-init/))

**Conclusion:** treat the marker path as unverified until one marker is observed from the exact target image through the already-authorized read-only console-output access. Do not infer bootstrap failure from an absent marker until this check passes. This is separate from interactive EC2 Serial Console access; `GetConsoleOutput` is the relevant read-only API documented for system-log retrieval.

## Safe marker format

Use a fixed, low-volume record with only static phase/state names and a numeric exit code, for example:

```text
LIBFUTURO_BOOTSTRAP phase=apt_update state=start
LIBFUTURO_BOOTSTRAP phase=apt_update state=ok exit=0
LIBFUTURO_BOOTSTRAP phase=dcv_install state=start
LIBFUTURO_BOOTSTRAP phase=dcv_install state=failed exit=1
LIBFUTURO_BOOTSTRAP phase=desktop_ready state=ready
```

Emit a `start` record immediately before each failure-prone phase, a completion record after it, and a final `ready` record only after the DCV service is confirmed started. A fail-fast error trap can report the current fixed phase and `$?`; do not include the command text, expanded variables, URLs, exception text, environment, account/resource identifiers, or credentials. Once marker delivery and output freshness are proven, a last-observed `start` without completion narrows the phase that stopped; otherwise, missing markers are inconclusive. An explicit failure record gives its numeric exit status. Keep writing the normal short marker to stdout so it enters cloud-init's documented output path. If the target's serial device is confirmed available, also write the same marker directly to `/dev/ttyS0`, suppressing only that secondary write error so diagnostics cannot turn a successful setup step into a bootstrap failure; AWS documents `ttyS0` as the Linux EC2 serial port.

When retrieving output, extract only these marker lines for the project record. Keep the full console response out of repository files and logs.

The IAM permission is not a server-side output filter: a principal granted `ec2:GetConsoleOutput` for matching tagged instances can call the API directly and retrieve the raw console buffer. The helper can filter its own output, but IAM cannot force a role holder to use that helper. Keep the permission on the dedicated short-lived role and restrict it to the disposable project/environment-tagged instances. The maintainer approved this exact permission; application and the marker-delivery check remain pending.

## Limits

- The exact Ubuntu 24.04 AMI's kernel console and cloud-init output configuration was not inspected or exercised.
- API output can be buffered and stale relative to the current guest state; absence of a marker is not proof that the phase did not run.
- A marker identifies progress only. It does not establish successful desktop startup, DCV TLS readiness, D-Bus, portal, or audio behavior.
- This research note does not itself authorize provisioning, console queries, or policy changes. The maintainer's bounded-run and exact permission approvals are recorded in [the workstream state](../../STATE.md); a retry remains deferred until the approved diagnostic path is applied and locally checked.

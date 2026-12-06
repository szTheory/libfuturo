# Linux player review

The independent review checked transactional replacement, held input, the save baseline and descriptor ownership, and the standalone build. It found two issues that affect normal operation:

- Audio submission could omit a frame to hold the queue cap without changing player status. The title now indicates interruption, then clears it when the queue recovers. A focused check forces both transitions.
- The detached container wait could hang indefinitely or leave a container after interruption. The runner uses a deadline and a cleanup trap for its uniquely named container.

The build also required one packaging correction. Nesturbator is linked through the public SDK even when the player exposes only A78 and DMG. The SDK now installs its pinned license and third-party notices, and the player installs them with the other required notices.

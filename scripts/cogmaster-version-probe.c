/* SPDX-License-Identifier: Apache-2.0 */
/*
 * Manual probe: prints the runtime version tuple of a linked Cogmaster
 * library. The behaviour revision is not exposed as a header macro, so the
 * LibFuturo receipt takes it from this call rather than from a header grep.
 *
 *   cc scripts/cogmaster-version-probe.c -I<extracted>/include \
 *      <extracted>/lib/libcogmaster.a -o <scratch>/probe
 *
 * Not part of the build, not run by scripts/check.sh.
 */
#include <stdio.h>

#include "cogmaster.h"

int main(void) {
  cogmaster_versions versions = {0};
  versions.size = (uint32_t)sizeof(versions);
  const cogmaster_status status = cogmaster_get_versions(&versions);
  printf("status=%u lib=%u.%u.%u api=%u abi=%u behaviour=%u state=%u\n",
         (unsigned)status, (unsigned)versions.library_major,
         (unsigned)versions.library_minor, (unsigned)versions.library_patch,
         (unsigned)versions.api, (unsigned)versions.abi,
         (unsigned)versions.behaviour, (unsigned)versions.state);
  return status == COGMASTER_STATUS_OK ? 0 : 1;
}

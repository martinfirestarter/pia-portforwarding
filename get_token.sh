#!/bin/sh
#
# Get token from PIA API.

DIR="$(dirname "$(readlink -f "$0")")"
readonly DIR
. "${DIR}/common.sh"
. "${DIR}/settings.sh"

################################################################################
# This function creates a timestamp 24 hours in the future.
# Globals:
#   None
# Arguments:
#   None
# Outputs:
#   Epoch timestamp 24 hours in the future.
# Returns:
#   0
################################################################################
timeout_timestamp() {
  # Timestamp 24 hours.
  date -j -v+1d +%s 2>/dev/null
  return 0
}

################################################################################
# Main entrypoint.
# Globals:
#   OVPN_IFACE
#   PIA_USER
#   PIA_PASS
# Arguments:
#   None
# Outputs:
#   None
# Returns
#   0 on sucess,
#   1 on error.
################################################################################
main() {
  # Now make sure we can use curl and jq.
  check_tool curl || return 1
  check_tool jq || return 1

  # Only allow script to run as root.
  uid="$(id -u 2>/dev/null)"
  if [ "${uid}" -ne 0 ]; then
    err "This script needs to be run as root. Try again with 'sudo $0'"
    return 1
  fi

  token_expiration="$(timeout_timestamp)"
  generate_token_response="$(curl --silent --location --request POST \
    --interface "${OVPN_IFACE}" \
    "https://www.privateinternetaccess.com/api/client/v2/token" \
    --form "username=${PIA_USER}" \
    --form "password=${PIA_PASS}" 2>/dev/null)"
  token="$(echo "${generate_token_response}" \
    | jq --raw-output ".token" 2>/dev/null)"
  if [ -z "${token}" ]; then
    err "Could not authenticate with the login credentials provided!"
    return 1
  fi

  echo "${token}"
  echo "${token_expiration}"
  return 0
}

main "$@"
exit $?

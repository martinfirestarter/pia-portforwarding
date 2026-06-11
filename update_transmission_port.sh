#!/bin/sh
#
# Remote update of the Transmisson port.

DIR="$(dirname "$(readlink -f "$0")")"
readonly DIR
. "${DIR}/settings.sh"
. "${DIR}/common.sh"

################################################################################
# Main entrypoint.
# Globals:
#   TRANSMISSION_URL
#   TRANSMISSION_USER
#   TRANSMISSION_PASS
# Arguments:
#   1: New port.
# Outputs:
#   None
# Returns
#   0 on sucess,
#   1 on error.
################################################################################
main() {
  pf_port="$1"

  # Check if Transmission host is reachable.
  transmission_host="$(echo "${TRANSMISSION_URL}" \
    | awk -F / '{print $3}' \
    | awk -F : '{print $1}')"
  ping -c 1 -t 1 -q "${transmission_host}" >/dev/null 2>&1
  ping_rc=$?
  if [ "${ping_rc}" -ne 0 ]; then
    err "Transmission host ${transmission_host} is not reachable! Port update skipped."
    return 1
  fi
  # Check if the Transmission RPC service is running
  curl --silent --connect-timeout 10 \
    "${TRANSMISSION_URL}" >/dev/null 2>&1
  curl_rc=$?
  if [ "${curl_rc}" -ne 0 ]; then
    err "Transmission service is NOT reachable on ${TRANSMISSION_URL}. Check the service."
    return 1
  fi
  # Update the Transmission port
  session_header=$(curl \
    --silent --user "${TRANSMISSION_USER}:${TRANSMISSION_PASS}" \
    "${TRANSMISSION_URL}" \
    | sed 's/.*<code>//g;s/<\/code>.*//g')
  if [ -n "${session_header}" ]; then
    get_data="{\"method\": \"session-get\"}"
    get_port="$(curl --user "${TRANSMISSION_USER}:${TRANSMISSION_PASS}" \
      --silent "${TRANSMISSION_URL}" \
      --data "${get_data}" --header "${session_header}" \
      | jq --raw-output '.arguments."peer-port"' )"
    if [ "${get_port}" -ne "${pf_port}" ]; then
      set_data="{\"method\": \"session-set\", \"arguments\": { \"peer-port\" : ${pf_port} } }"
      set_port="$(curl --user "${TRANSMISSION_USER}:${TRANSMISSION_PASS}" \
        --silent "${TRANSMISSION_URL}" \
        --data "${set_data}" --header "${session_header}" \
        | jq --raw-output '.result' )"
      if [ "${set_port}" = "success" ]; then
        info "New port ${pf_port} successfully updated in remote Transmission system."
      else
        err "Failed to update the port. Response from RPC was: \"${set_port}\"."
        return 1
      fi
    fi
  fi
  return 0
}

main "$@"
exit $?

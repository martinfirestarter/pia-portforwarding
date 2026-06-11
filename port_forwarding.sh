#!/bin/sh
#
# Main script to get port from PIA and optionally set it in local config and
# Transmission.

DIR="$(dirname "$(readlink -f "$0")")"
readonly DIR
. "${DIR}/settings.sh"
. "${DIR}/common.sh"

################################################################################
# Main entrypoint.
# Globals:
#   DIR
#   OVPN_IFACE
#   UPDATE_ALIAS
#   UPDATE_TRANSMISSION
# Arguments:
#   None
# Outputs:
#   None
# Returns
#   0 on sucess,
#   1 on error.
################################################################################
main() {
  # Now we make sure we can use curl and jq.
  check_tool curl || return 1
  check_tool jq || return 1

  token_exp=0
  expires_at=0

  pf_hostname="privateinternetaccess.com"
  pf_gateway="$(traceroute -i "${OVPN_IFACE}" -m 1 "${pf_hostname}" \
    2>/dev/null \
    | tail --lines=1 \
    | awk '{print $2}')"

  while true; do
    now="$(date +%s)"
  
    if [ "${token_exp}" -lt "$((now - 900))" ]; then
      token_raw="$("${DIR}/get_token.sh")"
      if [ -z "${token_raw}" ]; then
        sleep 900
        continue
      fi
      pia_token="$(echo "${token_raw}" | awk 'NR == 1')"
      token_exp="$(echo "${token_raw}" | awk 'NR == 2')"
    fi

    if [ "${expires_at}" -lt "$((now - 900))" ]; then

      payload_and_signature="$(curl --silent --max-time 5 \
        --interface "${OVPN_IFACE}" --insecure \
        --get --data-urlencode "token=${pia_token}" \
        "https://${pf_gateway}:19999/getSignature")"

      # Check if the payload and the signature are OK.
      # If they are not OK, wait and try again in next loop.
      if [ "$(echo "${payload_and_signature}" \
          | jq --raw-output '.status')" != "OK" ]; then
        err "The payload_and_signature variable does not contain an OK status."
        sleep 900
        continue
      fi
      info "Got new signature"

      # We need to get the signature out of the previous response.
      # The signature will allow the us to bind the port on the server.
      signature="$(echo "${payload_and_signature}" \
        | jq --raw-output '.signature')"

      # The payload has a base64 format. We need to extract it from the
      # previous response and also get the following information out:
      # - port: This is the port you got access to
      # - expires_at: this is the date+time when the port expires
      payload="$(echo "${payload_and_signature}" | jq --raw-output '.payload')"
      port="$(echo "${payload}" | base64 --decode | jq --raw-output '.port')"

      # The port normally expires after 2 months.
      expires_at_raw="$(echo "${payload}" \
        | base64 --decode \
        | jq --raw-output '.expires_at')"
      expires_at="$(date -j -f %Y-%m-%dT%H:%M:%S. \
        "${expires_at_raw}" +%s 2>/dev/null)"
      
      info "The port is ${port} and it will expire on ${expires_at_raw}."
    fi
  
    # Now we have all required data to create a request to bind the port.
    # We will repeat this request every 15 minutes, in order to keep the port
    # alive. The servers have no mechanism to track your activity, so they
    # will just delete the port forwarding if you don't send keepalives.
    bind_port_response="$(curl --get --silent --max-time 5 \
      --interface "${OVPN_IFACE}" --insecure \
      --data-urlencode "payload=${payload}" \
      --data-urlencode "signature=${signature}" \
      "https://${pf_gateway}:19999/bindPort")"

    # If port did not bind, just wait and try in next loop.
    if [ "$(echo "${bind_port_response}" \
        | jq --raw-output '.status')" != "OK" ]; then
      err "The API did not return OK when trying to bind port."
      sleep 900
      continue
    fi
    info "Bound the port successfully"

    info "Forwarded port ${port}"
    info "Refreshed on $(date)"
    info "Expires on ${expires_at_raw}"

    if [ "${UPDATE_ALIAS}" -eq 1 ]; then
      "${DIR}/update_port_alias.sh" "${port}"
    fi

    if [ "${UPDATE_TRANSMISSION}" ]; then
      "${DIR}/update_transmission_port.sh" "${port}"
    fi

    # sleep 15 minutes
    sleep 900
  done

  return 0
}

main "$@"
exit $?

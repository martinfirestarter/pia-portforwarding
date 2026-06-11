#!/bin/sh
#
# Set new port number to alias.

DIR="$(dirname "$(readlink -f "$0")")"
readonly DIR
. "${DIR}/settings.sh"
. "${DIR}/common.sh"

################################################################################
# Main entrypoint.
# Globals:
#   PORT_ALIAS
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

  # Now we make sure we can use xmlstarlet.
  check_tool xml || return 1

  # pfSense config file and tempconfig location
  conf_file='/cf/conf/config.xml'
  tmp_conf_file='/tmp/tmpconfig.xml'

  # Get current NAT port number using xmlstarlet to parse the config file.
  nat_port="$(xml select --template \
    --value-of "//alias[name=\"${PORT_ALIAS}\"]/address" "${conf_file}")"

  reload_cfg=0

  # If the acquired port is the same as already configured do not pointlessly
  # reload config.
  if [ "${nat_port}" -eq "${pf_port}" ]; then
    reload_cfg=0
    info "Acquired port ${pf_port} equals the already configured port ${nat_port} - no action required."
	else
    # If the port has changed update the tempconfig file and reset the log cycle.
    info "Acquired NEW forwarding port: ${pf_port}, current NAT rule port: ${nat_port}"
    xml edit --update "//alias[name=\"${PORT_ALIAS}\"]/address" \
      --value "${pf_port}" "${conf_file}" >"${tmp_conf_file}"
    reload_cfg=1
  fi

  # Validate the XML file just to ensure we don't nuke whole configuration
  xml validate --quiet "${tmp_conf_file}"
  xmlval=$?
  if [ "${xmlval}" -ne 0 ]; then
	 error "Updated tempconf file ${tmp_conf_file} does not have valid XML format. Verify that the port alias is correct in script header and exists in pfSense Alias list"
	 return 1
  fi

  # If the updated tempconfig is valid and the port changed update and reload
  # config
  if [ "${reload_cfg}" -eq 1 ]; then
    cp "${conf_file}" "${conf_file}.bck"
    cp "${tmp_conf_file}" "${conf_file}"
    # Force pfSense to re-read it's config and reload the rules.
    rm /tmp/config.cache
    /etc/rc.filter_configure
    info "New port ${pf_port} updated in pfSense config file."
  fi

  return 0
}

main "$@"
exit $?

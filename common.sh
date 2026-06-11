# File to be sourced containing common functions.

################################################################################
# This function prints an error message to syslof.
# Globals:
#   None
# Arguments:
#   The error message.
# Outputs:
#   None
# Returns:
#   0
################################################################################
err() {
  logger -p daemon.err "[PIA-PF] $*"
  return 0
}

################################################################################
# This function prints an info message to syslog.
# Globals:
#   None
# Arguments:
#   The message.
# Outputs:
#   None
# Returns:
#   0
################################################################################
info() {
    logger -p daemon.info "[PIA-PF] $*"
  return 0
}

################################################################################
# This function allows you to check if the required tools have been installed.
# Globals:
#   None
# Arguments:
#   $1: The tool.
# Outputs:
#   None
# Returns:
#   0 if tool exists,
#   1 otherwise.
################################################################################
check_tool() {
  cmd="$1"
  if ! command -v "${cmd}" >/dev/null; then
    err "${cmd} could not be found. Please install ${cmd}."
    return 1
  fi
  return 0
}

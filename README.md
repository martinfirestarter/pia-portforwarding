# PIA Port Forwarding + Transmission support - Unofficial

PIA pfSense (Private Internet Access) port forwarding API script. Tested on
pfSense CE 2.8.1-RELEASE (amd64) and transmission-daemon 4.1.0-beta.2.

**Before starting make sure to have configured PIA on your pfSense according to
this guide:
https://blog.networkprofile.org/private-internet-access-vpn-on-pfsense/**

For a list of nextgen servers supporting port forwarding:
https://github.com/fm407/PIA-NextGen-PortForwarding/blob/master/nextgen-portforward-servers.txt

The scripts have variables that you must change in order for the script to work,
make sure to read the scripts before running them. All variables should be in a
separate `settings.sh` file.

Your pfSense needs the following packages: `xmlstarlet`, `jq`

Now you can follow this guide:

## Installation to pfSense

### Enable SSH on pfSense

System -> Advanced -> tick "Enable Secure Shell"  
![pfSense SSH](/imgs/ssh.png)

### Create alias for port forward

* Go to Firewall -> Aliases -> Ports
* Create new port with name "BitTorrent_port"
* Give it the current port (if you have it) or non-zero value

![pfSense Port Aliases](/imgs/port_alias.png)

### Create NAT rule for port-forward using the ALIAS instead of specific port

* Go to Firewall -> NAT
* Create new rule like below (some values could be different depending on your
  current VPN configuration)

![pfSense NAT](/imgs/nat.png)

### Add repository to pfSense

* Log in with root account to SSH.
* Copy this repository to a new directory called `pia-portforwarding` in the
  root home directory.
* `cp /root/pia-port-forwarding/TEMPLATE_settings.sh /root/pia-port-forwarding/settings.sh`
* Update settings in `settings.sh`.
* Do not log out, the session is needed in following steps.

### Create custom devd config file

* Make sure the VPN interface is `ovpnc1`, otherwise update `piaport.conf`.  
  ![VPN Interface](/imgs/interface.png)
* `mkdir /usr/local/etc/devd`
* `cp /root/pia-portfarwaring/piaport.conf /usr/local/etc/devd/`
* Restart devd: `service devd restart`

### Install packages

```shell
perl -pi -e 's/FreeBSD:\ \{\ enabled:\ no/FreeBSD:\ \{\ enabled:\ yes/g' /usr/local/etc/pkg/repos/FreeBSD.conf
perl -pi -e 's/FreeBSD:\ \{\ enabled:\ no/FreeBSD:\ \{\ enabled:\ yes/g' /usr/local/share/pfSense/pkg/repos/pfSense-repo.conf
pkg install xmlstarlet jq
```
Answer `y` to installation prompts.

### Install the service

* `cp  /root/pia-portforwarding/piaport.rc /usr/local/etc/rc.d/pia-portforwarding`
* `echo 'pia-portforwarding_enable="YES"' >>/etc/rc.conf.local`
* Disconnect fron SSH.

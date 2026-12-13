#!/bin/sh

set +h
LFSSCRIPTNAME=${BASH_SOURCE[0]}
echo; echo "AbdLFS: $(date +%Y%m%d-%H%M%S) - Starting $LFSSCRIPTNAME"; echo

LFSSTEPCOUNT=0

startStep() {
        LFSSTEP=$1
        LFSSTEPCOUNT=$((LFSSTEPCOUNT + 1))
        echo
        echo -e "##################################################################"
        echo -e "###  "
        echo -e "###  AbdLFS [$LFSSTEPCOUNT]: $(date +%Y%m%d-%H%M%S): Starting: $LFSSTEP  ($LFSSCRIPTNAME)"
        echo -e "###"
        echo
}

error_trap() {
	echo -e ""
	echo -e "+---------------------------+"
	echo -e "|   ERROR: Error trapped!   |"
	echo -e "+---------------------------+"
	exit -1
}

trap error_trap ERR

export LC_ALL=C
export LANGUAGE=C

# Try to avoid building of nls (i18n) in building of gettext based packages 
export LINGUAS=

# Go to source dir for extension packages
export EXTRAS=/extensions
cd $EXTRAS

# OpenSSL-1.0.1u
# Upgraded
# OpenSSL-1.1.1w (2025-01-25)
# From https://github.com/openssl/openssl/releases/download/OpenSSL_1_1_1w/openssl-1.1.1w.tar.gz
# Upgraded
# openssl-3.0.17 (2025-08-16)
# From https://github.com/openssl/openssl/releases/download/openssl-3.0.17/openssl-3.0.17.tar.gz

	startStep openssl-3.0.17
	tar -xzf openssl-3.0.17.tar.gz ; cd openssl-3.0.17

        archname=`$LFS/tools/tmpperl/bin/perl -MConfig -e 'print $Config{archname}'`
        export PERL5LIB="$LFS/tools/tmpperl/lib/5.10.0/$archname:$LFS/tools/tmpperl/lib/5.10.0"

	./config --openssldir=/etc/ssl --prefix=/usr shared zlib-dynamic
	make $MAKEJOBS \
		MANDIR=/usr/share/man

	# Does not install docs
	# Because docs installation requires pod2html
	make MANDIR=/usr/share/man install_sw install_ssldirs
	
	# Abud - no docs
	# install -v -d -m755 /usr/share/doc/openssl-0.9.8g 
	# cp -v -r doc/{HOWTO,README,*.{txt,html,gif}}  /usr/share/doc/openssl-0.9.8g

	cd $EXTRAS; rm -rf openssl-3.0.17


# Berkeley Yacc

	startStep byacc-20091027
	tar -xzf byacc.tar.gz; cd byacc-20091027/
	./configure --prefix=/usr
	make $MAKEJOBS
	make install
	cd $EXTRAS; rm -rf byacc-20091027

# Added 20230812
# Expat-2.2.10

	startStep expat-2.2.10
	tar -xf expat-2.2.10.tar.bz2; cd expat-2.2.10
	./configure --prefix=/usr 
	make $MAKEJOBS
	make install
	cd $EXTRAS; rm -rf expat-2.2.10

# Added 20260327
# Libssh2-1.11.1.tar.gz
# From https://libssh2.org/download/libssh2-1.11.1.tar.bz2

	startStep libssh2-1.11.1
	tar -xzf libssh2-1.11.1.tar.gz; cd libssh2-1.11.1
	./configure 	--prefix=/usr 			\
			--disable-examples-build
	make $MAKEJOBS
	make install
	cd $EXTRAS; rm -rf libssh2-1.11.1

# Curl

	startStep curl-7.82.0
	tar -xzf curl-7.82.0.tar.gz; cd curl-7.82.0
	./configure 	--prefix=/usr 			\
			--disable-static 		\
			--with-openssl 			\
			--enable-threaded-resolver	\
			--with-ca-path=/etc/ssl/certs
	make $MAKEJOBS
	make install
	cd $EXTRAS; rm -rf curl-7.82.0

# Libpcap-1.0.0
# Upgraded to
# Libpcap-1.7.4o
	
	startStep libpcap-1.7.4
	tar -xzf libpcap-1.7.4.tar.gz; cd libpcap-1.7.4
	./configure --prefix=/usr
	# Do not install static lib
	sed -i '/INSTALL_DATA.*libpcap.a\|RANLIB.*libpcap.a/ s/^/#/' Makefile
	make $MAKEJOBS
	make install
	cd $EXTRAS; rm -rf libpcap-1.7.4

# ntp-4.2.4p0
# Upgraded to 
# ntp-4.2.8p15 (2025-01-25)
# From https://www.eecis.udel.edu/~ntp/ntp_spool/ntp4/ntp-4.2/ntp-4.2.8p15.tar.gz

	startStep Ntp-4.2.8p15
	tar -xf ntp-4.2.8p15.tar.gz; cd ntp-4.2.8p15

	#From: Linux from Stratch 11.0
	groupadd -g 87 ntp
	useradd -c "Network Time Protocol" -d /var/lib/ntp -u 87 -g ntp -s /bin/false ntp
	
	sed -e 's/"(\\S+)"/"?([^\\s"]+)"?/' -i scripts/update-leap/update-leap.in

	sed -e 's/#ifndef __sun/#if !defined(__sun) \&\& !defined(__GLIBC__)/' -i libntp/work_thread.c

	./configure \
	    --prefix=/usr			\
            --bindir=/usr/sbin			\
            --sysconfdir=/etc			\
            --enable-linuxcaps			\
            --with-lineeditlibs=readline	\
            --docdir=/usr/share/doc/ntp-4.2.8p1

	make install
	install -v -o ntp -g ntp -d /var/lib/ntp

	cat > /etc/ntp.conf << "EOF"
# Africa
server tock.nml.csir.co.za
# Asia
server 0.asia.pool.ntp.org
# Australia
server 0.oceania.pool.ntp.org
# Europe
server 0.europe.pool.ntp.org
# North America
server 0.north-america.pool.ntp.org
# South America
server 2.south-america.pool.ntp.org

driftfile /var/cache/ntp.drift
pidfile /var/run/ntpd.pid
EOF

	ln -v -sf ../init.d/setclock /etc/rc.d/rc0.d/K46setclock &&
	ln -v -sf ../init.d/setclock /etc/rc.d/rc6.d/K46setclock

	cd $EXTRAS; rm -rf ntp-4.2.8p15


# blfs-bootscripts-20080816.tar.bz2

	startStep blfs-bootscripts-20080816
	tar -xjf blfs-bootscripts-20080816.tar.bz2; cd blfs-bootscripts-20080816
	#	make install-ntp
	make install-fcron
	#	make install-service-dhcpcd
	make install-sshd
	cd $EXTRAS; rm -rf blfs-bootscripts-20080816

# Adjusting boot scripts

	startStep Adjusting-boot-scripts
	sed -i '1,$s/read ENTER//' /etc/rc.d/init.d/functions

# cronie-1.4.4.tar.gz

	startStep cronie-1.4.4
	tar -xf cronie-1.4.4.tar.gz; cd cronie-1.4.4
	./configure --prefix=/usr --localstatedir=/var --sysconfdir=/etc

	make
	make install

	mv /etc/rc.d/init.d/fcron /etc/rc.d/init.d/crond
	sed -i -e '1,$s/fcron/crond/g' /etc/rc.d/init.d/crond

	#rc3.d/S40fcron rc6.d/K08fcron rc2.d/S40fcron rc0.d/K08fcron rc5.d/S40fcron rc1.d/K08fcron /rc4.d/S40fcron
	for f in $(find /etc/rc.d -name '*fcron*')
	do
		nname=`echo $f | sed -e 's/fcron/crond/'`
		rm -f $f
		ln -s ../init.d/crond $nname
	done

	mkdir -pv /usr/var/spool/cron
	mkdir -pv /etc/cron.d

	cd $EXTRAS; rm -fr cronie-1.4.4

## fcron-3.0.3
#
#	tar -xzf fcron-3.0.3.src.tar.gz; cd fcron-3.0.3
#
#	cat >> /etc/syslog.conf << "EOF"
## Begin fcron addition to /etc/syslog.conf
#cron.* -/var/log/cron.log
## End fcron addition
#EOF
#
#	/etc/rc.d/init.d/sysklogd reload
#
#	groupadd -g 22 fcron && useradd -d /dev/null -c "Fcron User" -g fcron -s /bin/false -u 22 fcron
#	
#	./configure --prefix=/usr --sysconfdir=/etc --localstatedir=/var \
#		--without-sendmail --with-boot-install=no &&
#
#	make 
#
#	make install
#
#	cd $EXTRAS; rm -rf fcron-3.0.3 
#

# Added UnZip 6.0
# From 'https://sourceforge.net/projects/infozip/files/UnZip 6.x (latest)/UnZip 6.0/unzip60.tar.gz'
# From https://sourceforge.net/projects/infozip/files/UnZip%206.x%20%28latest%29/UnZip%206.0/unzip60.tar.gz

	startStep unzip60
	tar -xf unzip60.tar.gz ; cd unzip60
	make -f unix/Makefile generic
	make prefix=/usr MANDIR=/usr/share/man/man1  -f unix/Makefile install
	cd $EXTRAS; rm -rf unzip60

# dhcpcd-3.0.19

	startStep dhcpcd-3.0.19
	tar -xjf dhcpcd-3.0.19.tar.bz2 ; cd dhcpcd-3.0.19
	make $MAKEJOBS
	make install

	install -v -d /etc/sysconfig/network-devices/ifconfig.eth0 &&
	cat > /etc/sysconfig/network-devices/ifconfig.eth0/dhcpcd << "EOF"
ONBOOT="yes"
SERVICE="dhcpcd"
DHCP_START="<insert appropriate start options here>"
DHCP_STOP="-k <insert additional stop options here>"
# Set PRINTIP="yes" to have the script print
# the DHCP assigned IP address
PRINTIP="no"
# Set PRINTALL="yes" to print the DHCP assigned values for
# IP, SM, DG, and 1st NS. This requires PRINTIP="yes".
PRINTALL="no"
EOF

	cd $EXTRAS; rm -rf dhcpcd-3.0.19

# rsync-3.0.2

	startStep rsync-3.0.2
	tar -xzf rsync-3.0.2.tar.gz ; cd rsync-3.0.2
	
	# Abud - not going to use as deamon
	# groupadd -g 48 rsyncd &&
	# useradd -c "rsyncd Daemon" -d /home/rsync -g rsyncd -s /bin/false -u 48 rsyncd

	./configure --prefix=/usr 
	make $MAKEJOBS
	make install

	cd $EXTRAS; rm -rf rsync-3.0.2

# openssh-7.3p1 
# Upgraded to
# openssh-8.7p1.tar.gz (2025-01-25, cause openssl)
# From https://ftp.openbsd.org/pub/OpenBSD/OpenSSH/portable/openssh-8.7p1.tar.gz
# Upgraded to
# openssh-10.0p2.tar.gz (06-Apr-2026)
# From https://ftp.openbsd.org/pub/OpenBSD/OpenSSH/portable/openssh-10.0p2.tar.gz
# Upgraded to
# openssh-10.3p1.tar.gz (12-Jul-2026)
# From https://cdn.openbsd.org/pub/OpenBSD/OpenSSH/portable/openssh-10.3p1.tar.gz


	startStep openssh-10.3p1.tar.gz
	tar -xzf openssh-10.3p1.tar.gz
	cd openssh-10.3p1
	
	install -v -m700 -d /var/lib/sshd &&
	chown -v root:sys /var/lib/sshd &&
	groupadd -g 50 sshd &&
	useradd -c 'sshd PrivSep' -d /var/lib/sshd -g sshd -s /bin/false -u 50 sshd

	./configure --prefix=/usr \
            --sysconfdir=/etc/ssh                    \
            --with-privsep-path=/var/lib/sshd        \
            --with-default-path=/bin:/usr/bin        \
            --with-superuser-path=/bin:/sbin:/usr/sbin:/usr/bin \
            --with-pid-dir=/var/run

	make $MAKEJOBS

	# Abud - install manuals ok, docs no
	make install &&
	install -v -m755    contrib/ssh-copy-id /usr/bin &&
	install -v -m644    contrib/ssh-copy-id.1 /usr/share/man/man1

	# Abud - docs no
	# install -v -m755 -d /usr/share/doc/openssh-9.9p2
	# install -v -m644    INSTALL LICENCE OVERVIEW README* /usr/share/doc/openssh-9.9p2

	# Abud - fixme
	# echo "PermitRootLogin no" >> /etc/ssh/sshd_config

	cd $EXTRAS; rm -rf openssh-10.3p1

# popt-1.15

	startStep popt-1.15
	# Abud - required by redhat logrotate
	tar -xzf popt-1.15.tar.gz; cd popt-1.15
	./configure --prefix=/usr
	make $MAKEJOBS
	make install
	cd $EXTRAS; rm -rf popt-1.15


# logrotate-3.7.1

	startStep logrotate-3.7.1
	# Using redhat logrotate
	tar -xzf ./logrotate-3.7.1.tar.gz; cd logrotate-3.7.1
	make $MAKEJOBS
	make install

	mkdir -pv /etc/logrotate.d

	cat > /etc/logrotate.conf << EOF
# Default AbdLFS logrotate config
weekly
nomail
notifempty
rotate 5
create 0664 root sys
compress

/var/log/wtmp {
    monthly
    create 0664 root utmp
    rotate 2
}

include /etc/logrotate.d
EOF

	cat > /etc/logrotate.d/sys.log << EOF
/var/log/all.log {
   size   200k
   rotate 5
   weekly
   postrotate
      /bin/killall -HUP syslogd
   endscript
}
EOF


	chmod -v 0644 /etc/logrotate.conf
	chmod -v 0644 /etc/logrotate.d/sys.log

	# Adding cron entry
	cat > /etc/cron.d/logrotate << 'EOF'
0 4 * * * root /usr/sbin/logrotate /etc/logrotate.conf
EOF

	chmod 644 /etc/cron.d/logrotate

	cd $EXTRAS; rm -rf logrotate-3.7.1
	
# hdparm-7.7

	startStep hdparm-7.7
	tar -xzf hdparm-7.7.tar.gz; cd hdparm-7.7
	make $MAKEJOBS
	make install
	cd $EXTRAS; rm -rf hdparm-7.7

# ethtool

	startStep ethtool-2.6.33-pre1
	tar -xzf ethtool-2.6.33-pre1.tar.gz; cd ethtool-2.6.33-pre1
	./configure --prefix=/usr
	make $MAKEJOBS
	make install
	cd $EXTRAS; rm -rf ethtool-2.6.33-pre1

# tcpdump

	startStep tcpdump-4.9.1
	tar -xzf tcpdump-4.9.1.tar.gz; cd tcpdump-4.9.1
	./configure --prefix=/usr
	# Makefile install the binary twice, named tcpdump and tcpdump.`cat {$srcdir}/VERSION` -> tcpdump.4.9.1
	sed -i '/INSTALL_PROGRAM.*cat.*VERSION/d' Makefile
	make $MAKEJOBS
	make install
	cd $EXTRAS; rm -rf tcpdump-4.9.1

# Screen

	startStep screen-4.0.3
	tar -xzf screen-4.0.3.tar.gz; cd screen-4.0.3
	./configure --prefix=/usr --with-sys-screenrc=/etc/screenrc
	make $MAKEJOBS
	make install
cat <<EOF > /etc/screenrc
startup_message off
#caption always "%-Lw%{= B}%50>%n%f* %t%{-}%+Lw%< %{=b B} %H %{-}  %d/%m/%Y"
vbell off
startup_message off
hardstatus string "[screen %n%?: %t%?] %h"
hardstatus alwayslastline " %c | %w"
pow_detach_msg "Screen session of $LOGNAME $:cr:$:nl:ended."
#caption always "%-Lw%{= B}%50>%n%f* %t%{-}%+Lw%< %{=b B} %H %{-}  %d/%m/%Y"
defscrollback 65000

# Change the xterm initialization string from is2=\E[!p\E[?3;4l\E[4l\E>
# (This fixes the "Aborted because of window size change" konsole symptoms found
#  in bug #134198)
termcapinfo xterm 'is=\E[r\E[m\E[2J\E[H\E[?7h\E[?1;4;6l'
EOF

	cd $EXTRAS; rm -rf screen-4.0.3

# nmap

	startStep nmap-7.40
	tar -xjf nmap-7.40.tar.bz2; cd nmap-7.40
	./configure --prefix=/usr --without-nmapfe --disable-nls
	make $MAKEJOBS
	make install
	cd $EXTRAS; rm -rf nmap-7.40

# lsof

	startStep lsof_4.88
        tar -xjf lsof_4.88.tar.bz2; cd lsof_4.88
        tar -xf lsof_4.88_src.tar; cd lsof_4.88_src;
        ./Configure -n linux
	make $MAKEJOBS
        install -v -m0755 -o root -g root lsof /usr/bin
	cd $EXTRAS; rm -rf lsof_4.88

# openvpn-2.4.6
# Upgraded 
# openvpn-2.6.14
# From: https://build.openvpn.net/downloads/releases/openvpn-2.6.14.tar.gz

	startStep openvpn-2.6.14
	tar -xzf openvpn-2.6.14.tar.gz; cd openvpn-2.6.14
	./configure --prefix=/usr --enable-iproute2 --disable-lzo --disable-plugin-auth-pam --disable-lz4
	make $MAKEJOBS
	make install
	cd $EXTRAS; rm -rf openvpn-2.6.14

# xz-utils

	startStep xz-5.2.2
	tar -xzf xz-5.2.2.tar.gz; cd xz-5.2.2
	./configure --prefix=/usr --libdir=/lib --disable-nls
	make $MAKEJOBS
	make pkgconfigdir=/usr/lib/pkgconfig install
	cd $EXTRAS; rm -rf xz-5.2.2

# Added
# Libxml2-2.9.14
# From https://download.gnome.org/sources/libxml2/2.9/libxml2-2.9.14.tar.xz

	startStep libxml2-2.9.14
	tar -xf libxml2-2.9.14.tar.xz; cd libxml2-2.9.14
	./configure --prefix=/usr --disable-static --with-history
	make $MAKEJOBS
	make install
	cd $EXTRAS; rm -rf libxml2-2.9.14

# Added
# strace-4.9

	startStep strace-4.9
	tar -xJf strace-4.9.tar.xz; cd strace-4.9
	./configure --prefix=/usr
	make $MAKEJOBS
	make install
	cd $EXTRAS; rm -rf strace-4.9

# Added
# lrzsz-0.12.20

	startStep lrzsz-0.12.20
	tar -xzf lrzsz-0.12.20.tar.gz; cd lrzsz-0.12.20
	./configure --prefix=/usr
	make $MAKEJOBS
	make install
	ln -s lsz /usr/bin/sz
	ln -s lrz /usr/bin/rz
	cd $EXTRAS; rm -rf lrzsz-0.12.20

# Added
# Lm-sensors-3-5-0

	startStep lm-sensors-3-5-0
	tar -xzf lm-sensors-3-5-0.tar.gz; cd lm-sensors-3-5-0
	sed -i -e "s/! which/! whereis/" Makefile
	sed -i -e "sX/usr/localX/usrX" Makefile
	make $MAKEJOBS
	make install
	cd $EXTRAS; rm -rf lm-sensors-3-5-0

# Added
# Parted-3.1

	startStep parted-3.1
	tar -xf parted-3.1.tar.gz; cd parted-3.1
	./configure \
		--disable-nls \
		--disable-device-mapper --disable-static --prefix=/usr \
		--sbindir=/sbin --bindir=/sbin --libdir=/lib --libexecdir=/lib
	make $MAKEJOBS
	make install
	cd $EXTRAS; rm -rf parted-3.1

# Added
# Iptables-1.4.21

	startStep iptables-1.4.21
	tar -xjf iptables-1.4.21.tar.bz2; cd iptables-1.4.21
	./configure \
	    --prefix=/usr                       \
	    --bindir=/sbin --sbindir=/sbin --sbindir=/sbin  \
	    --libdir=/lib --libexecdir=/lib                 \
	    --with-pkgconfigdir=/usr/lib/pkgconfig
	make $MAKEJOBS
	make install
	cd $EXTRAS; rm -rf iptables-1.4.21

# Added
# libtasn1-4.3
# Needed by gnutls-3.4.5

	startStep libtasn1-4.3
	tar -xf libtasn1-4.3.tar.gz; cd libtasn1-4.3
	./configure --prefix=/usr --disable-static
	make $MAKEJOBS
	make install
	cd $EXTRAS; rm -rf libtasn1-4.3

# Added
# nettle-3.1.1
# Needed by new gnutls-3.4.5

	startStep nettle-3.1.1
	tar -xf nettle-3.1.1.tar.gz; cd nettle-3.1.1
	./configure --prefix=/usr
	make $MAKEJOBS
	make install
	cd $EXTRAS; rm -rf nettle-3.1.1

# Added
# gnutls-3.4.5
# Needed by new wget-1.21

	startStep gnutls-3.4.5
	tar -xf gnutls-3.4.5.tar.xz; cd gnutls-3.4.5
	./configure --prefix=/usr --without-p11-kit
	make $MAKEJOBS
	make install
	cd $EXTRAS; rm -rf gnutls-3.4.5

# Added
# Wget-1.12
# Updraded to
# Wget-1.21

	startStep wget-1.21
	tar -xzf wget-1.21.tar.gz; cd wget-1.21
	./configure --prefix=/usr --sysconfdir=/etc --disable-nls --disable-iri --disable-nls
	make $MAKEJOBS
	make install
	cd $EXTRAS; rm -rf wget-1.21

# Added
# Sudo-1.8.25
# From http://www.sudo.ws/dist/sudo-1.8.25.tar.gz

	startStep sudo-1.8.25
	tar -xf sudo-1.8.25.tar.gz; cd sudo-1.8.25
	./configure --prefix=/ --libexecdir=/lib --with-secure-path --with-all-insults --with-env-editor \
	            --datarootdir=/usr/share \
	            --includedir=/usr/include \
	            --with-passprompt="[sudo] password for %p: " 
	make $MAKEJOBS
	make install
	cat > /etc/sudoers << "EOF"
Defaults env_reset
Defaults secure_path="/sbin:/bin:/usr/sbin:/usr/bin"
%sudo ALL=(ALL:ALL) ALL
EOF
	cd $EXTRAS; rm -rf sudo-1.8.25

# Added
# Pcre2-10.49
# From https://github.com/PCRE2Project/pcre2/releases/download/pcre2-10.49/pcre2-10.49.tar.bz2

	startStep pcre2-10.49
	tar -xf pcre2-10.49.tar.bz2; cd pcre2-10.49
	./configure \
            --prefix=/usr \
	    --docdir=/usr/share/doc/pcre2-10.49 \
	    --enable-unicode \
	    --enable-jit \
	    --enable-pcre2-16 \
	    --enable-pcre2-32 \
	    --enable-pcre2grep-libz \
	    --enable-pcre2grep-libbz2 \
	    --enable-pcre2test-libreadline \
	    --disable-static 
	make $MAKEJOBS
	make install
	cd $EXTRAS; rm -rf pcre2-10.49

# Added
# Dmidecode-2.11

	startStep dmidecode-2.11
	tar -xzf dmidecode-2.11.tar.gz
	cd dmidecode-2.11
	gunzip -c ../dmidecode_r1.176.patch.gz > ../dmidecode_r1.176.patch
	patch dmidecode.c ../dmidecode_r1.176.patch
	sed -i 	-e '1,$s#PROGRAMS := dmidecode \$(PROGRAMS-\$(MACHINE))#PROGRAMS := dmidecode#g' \
		-e '1,$s#prefix  = /usr/local#prefix  = /usr#g' Makefile
#		-e '1,$s#install : install-bin install-man install-doc#install : install-bin#g' Makefile
	make $MAKEJOBS
	make install
	cd $EXTRAS; rm -rf dmidecode-2.11

# Added
# Pciutils-3.1.4

	startStep pciutils-3.1.4
	tar -xjf pciutils-3.1.4.tar.bz2
	cd pciutils-3.1.4
	sed -i 's#PREFIX=/usr/local#PREFIX=/usr#' Makefile
	make $MAKEJOBS
	make install
#	make PREFIX=$SRCDIR/$1/usr/local install
	cd $EXTRAS; rm -rf pciutils-3.1.4

# Added
# Smartmontools-6.3

	startStep smartmontools-6.3
	tar -xzf smartmontools-6.3.tar.gz
	cd smartmontools-6.3
	./configure --prefix=/usr --sysconfdir=/etc
	make $MAKEJOBS
	make install
	cd $EXTRAS; rm -rf smartmontools-6.3

# Added
# netcat-0.7.1

	startStep netcat-0.7.1
	tar -xf netcat-0.7.1.tar.gz
	cd netcat-0.7.1
	./configure --prefix=/usr
	make $MAKEJOBS
	make install
	cd $EXTRAS; rm -rf netcat-0.7.1

# Added
# libuv-v1.42.0 (2025-01-25, cause bind-9.16.20)
# From https://dist.libuv.org/dist/v1.42.0/libuv-v1.42.0.tar.gz

	startStep 'libuv-v1.42.0 (required by bind-9.16.20)'
	tar -xf libuv-v1.42.0.tar.gz
	cd libuv-v1.42.0

	# No Autogen in system yet.
	# This patch provides files that would be generated by autogen.sh
	touch configure.ac
	patch -p1 -d . < ../libuv-v1.42.0-no-autogen.patch
	chmod a+x ar-lib compile config.guess config.sub configure depcomp install-sh ltmain.sh missing
	./configure --prefix=/usr --disable-static
	sleep 10	# Out of Abud stupid mind, configure time should be enough. But...
	touch aclocal.m4 Makefile.in configure

	make $MAKEJOBS
	make install
	cd $EXTRAS; rm -rf libuv-v1.42.0


# Added
# bind-9.10.0-P2
# Upgraded to 
# bind-9.16.20 (2025-01-25, cause openssl)
# From ftp://ftp.isc.org/isc/bind9/9.16.20/bind-9.16.20.tar.xz

	startStep bind-9.16.20
	tar -xf bind-9.16.20.tar.xz
	cd bind-9.16.20

	./configure \
	    --prefix=/usr           \
            --sysconfdir=/etc       \
            --localstatedir=/var    \
            --mandir=/usr/share/man \
            --with-libtool          \
            --disable-static        \
	    --without-python	

	make $MAKEJOBS

	make -C lib install
	make -C bin/dig install

	cd $EXTRAS; rm -rf bind-9.16.20

# Added
# fio-2.21
# From https://git.kernel.org/pub/scm/linux/kernel/git/axboe/fio.git/snapshot/fio-2.21.tar.gz
# Upgraded to
# fio-3.38 (2025-01-26, cause new kernel)
# From https://brick.kernel.dk/snaps/fio-3.38.tar.gz

	startStep fio-3.38
	tar -xf fio-3.38.tar.gz
	cd fio-3.38
	./configure --prefix=/usr
	make $MAKEJOBS

	# Instead of make install
	# Install only fio executable and man. Not utilities
	install -m 755 -d /usr/bin
	install fio ./tools/genfio /usr/bin
	install -m 755 -d /usr/man/man1
	install -m 644 ./fio.1 /usr/man/man1

	cd $EXTRAS; rm -rf fio-3.38

# Added
# iputils-s20121221

	startStep iputils-s20121221
	tar -xf iputils-s20121221.tar.bz2
	cd iputils-s20121221
	mv Makefile Makefile.orig
	sed -e 's/USE_GNUTLS=yes/USE_GNUTLS=no/' Makefile.orig > Makefile
	make $MAKEJOBS
	cp arping /bin
	cd $EXTRAS; rm -rf iputils-s20121221

# Added
# minicom-2.8
# From https://salsa.debian.org/minicom-team/minicom/-/archive/2.8/minicom-2.8.tar.gz

	startStep minicom-2.8
	tar -xf minicom-2.8.tar.gz
	cd minicom-2.8
	mv Makefile.in Makefile.in.orig
	sed -e 's/SUBDIRS = doc extras man po lib src/SUBDIRS = doc extras man lib src/' Makefile.in.orig > Makefile.in
	./configure --prefix=/usr
	make $MAKEJOBS
	make install
	cd $EXTRAS; rm -rf minicom-2.8

# Added
# picocom-3.1
# From https://github.com/npat-efault/picocom/archive/refs/tags/3.1.tar.gz

	startStep picocom-3.1
	tar -xf picocom-3.1.tar.gz
	cd picocom-3.1
	make $MAKEJOBS
	strip picocom
	cp picocom /bin
	cp picocom.1 /usr/share/man/man.1
	cd $EXTRAS; rm -rf picocom-3.1

# Added
# Netperf-2.7.0
# From https://github.com/HewlettPackard/netperf/archive/refs/tags/netperf-2.7.0.tar.gz

	startStep netperf-2.7.0
	tar -xf netperf-2.7.0.tar.gz
	cd netperf-netperf-2.7.0
	./configure --prefix=/usr
	make $MAKEJOBS
	make install
	cd $EXTRAS; rm -rf netperf-netperf-2.7.0

# Added
# iperf3-3.1.3
# From https://iperf.fr/download/source/iperf-3.1.3-source.tar.gz

	startStep iperf-3.1.3
	tar -xf iperf-3.1.3-source.tar.gz
	cd iperf-3.1.3
	./configure --prefix=/usr
	make $MAKEJOBS
	make install
	cd $EXTRAS; rm -rf iperf-3.1.3

# Added
# pixman-0.22.2
# From https://cairographics.org/releases/pixman-0.22.2.tar.gz

        startStep pixman-0.22.2
        tar -xf pixman-0.22.2.tar.gz
        cd pixman-0.22.2
        ./configure --prefix=/usr
	make $MAKEJOBS
        make install
        cd $EXTRAS; rm -rf pixman-0.22.2

# Added
# qemu-4.2.0

	startStep Python-2.7.15-for-qemu
	tar -xf Python-2.7.15.tar.xz
	cd Python-2.7.15
	./configure --prefix=/tools/tmppython2
	make $MAKEJOBS
	make install
	cd ..
	rm -rf Python-2.7.15

	startStep glib-2.56.1.tar.xz-for-qemu
	tar -xf glib-2.56.1.tar.xz
	cd glib-2.56.1
	# Avoiding locales
	rm po/LINGUAS
	touch po/LINGUAS
	# Adding /tools/bin to access msgfmt (from toolchain gettext)
	SAVEDPATH=$PATH
	export PATH=$PATH:/tools/bin
	./configure --prefix=/usr --disable-libmount --with-pcre=internal --with-python=/tools/tmppython2/bin/python --disable-selinux --enable-gtk-doc-html=no --enable-gtk-doc=no
	make $MAKEJOBS
	make install
	export PATH=$SAVEDPATH
	cd ..
	rm -rf glib-2.56.1

	startStep qemu-4.2.0
	tar -xf qemu-4.2.0.tar.xz
	cd qemu-4.2.0

	rm -f pc-bios/edk2*
	touch pc-bios/edk2-licenses.txt

	mkdir build
	cd build

	export QEMU_ARCH=x86_64-softmmu
	CFLAGS=" -fno-asynchronous-unwind-tables -fno-unwind-tables" \
	../configure --python=/tools/tmppython2/bin/python \
		--prefix=/usr \
		--sysconfdir=/etc \
		--target-list=$QEMU_ARCH \
		--audio-drv-list=oss \
		--disable-curl \
		--disable-curses \
		--enable-virtfs \
		--disable-capstone \
		--disable-qom-cast-debug \
		--disable-cloop \
		--disable-dmg \
		--disable-parallels \
		--disable-sheepdog \
		--enable-trace-backend=nop \
		--disable-bochs \
		--disable-qed \
		--disable-libxml2 \
		--disable-tcg \
		--disable-debug-info

	sed -ie 's/TOOLS=qemu-ga.*/TOOLS=qemu-ga$(EXESUF) qemu-img$(EXESUF) fsdev\/virtfs-proxy-helper$(EXESUF)/' config-host.mak
	make $MAKEJOBS
	make install

	QS=/usr/share/qemu
	for x in $QS/*hppa* $QS/*ppc* $QS/*sparc* $QS/*s390* $QS/*slof.bin $QS/*u-boot* $QS/*skiboot* $QS/*riscv* $QS/trace-events-all $QS/*petalogix* $QS/palcode-clipper $QS/qemu-nsis.bmp 
	do
		rm -vf $x
	done

	rm -rf $QS/firmware

	ls $QS/keymaps/* | grep -v en-us | while read x; do rm -vf $x; done

	cd ..
	cd ..
	rm -rf qemu-4.2.0

# Added 20260329
# jq-1.8.1
# from https://github.com/jqlang/jq/releases/download/jq-1.8.1/jq-1.8.1.tar.gz

	startStep jq-1.8.1
	tar -xf jq-1.8.1.tar.gz
	cd jq-1.8.1
	./configure --prefix=/usr
	make $MAKEJOBS
	make install
	cd ..
	rm -rf jq-1.8.1

# Added
# libcaca-0.99.beta19
# from http://caca.zoy.org/files/libcaca/libcaca-0.99.beta19.tar.gz

	startStep libcaca-0.99.beta19
	tar -xf libcaca-0.99.beta19.tar.gz
	cd libcaca-0.99.beta19
	./configure --prefix=/usr --disable-network --disable-static
	make $MAKEJOBS
	make install
	rm -fv /usr/bin/cacademo /usr/bin/cacaserver
	cd ..
	rm -rf libcaca-0.99.beta19

# Added
# figlet-2.2.5
# From ftp://ftp.figlet.org/pub/figlet/program/unix/figlet-2.2.5.tar.gz

	startStep figleg-2.2.5
	tar -xf figlet-2.2.5.tar.gz
	cd figlet-2.2.5

	sed -i 's#prefix[[:space:]]*=.*#prefix  = /usr#'  Makefile
	sed -i 's#-Wall#-Wall -Wno-unused-value#' Makefile

	make
	make install

	strip --strip-all /usr/bin/figlet /usr/bin/chkfont

	cd ..
	rm -rf figleg-2.2.5

# Added
# toilet-0.3
# From http://caca.zoy.org/raw-attachment/wiki/toilet/toilet-0.3.tar.gz

	startStep toilet-0.3
	tar -xf toilet-0.3.tar.gz
	cd toilet-0.3

	./configure --prefix=/usr

	make
	make install

	strip --strip-all /usr/bin/toilet

	cd ..
	rm -rf toilet-0.3
	

# Added 2026-07-13
# libevent-2.1.13-stable.tar.gz
# from https://github.com/libevent/libevent/releases/download/release-2.1.13-stable/libevent-2.1.13-stable.tar.gz


	# Required by tmux
	startStep libevent-2.1.13-stable
	tar -xf libevent-2.1.13-stable.tar.gz
	cd libevent-2.1.13-stable
	./configure --prefix=/usr --disable-static
	make $MAKEJOBS
	make install
	cd ..
	rm -rf libevent-2.1.13-stable


# Added 2026-07-13
# tmux-3.7b.tar.gz
# from https://github.com/tmux/tmux/releases/download/3.7b/tmux-3.7b.tar.gz

	startStep tmux-3.7b
	tar -xf tmux-3.7b.tar.gz
	cd tmux-3.7b
	./configure --prefix=/usr
	make $MAKEJOBS
	make install
	cd ..
	rm -rf tmux-3.7b


# Added Sqlite-3.54.1 (2026-10-24)
# From https://sqlite.org/2026/sqlite-autoconf-3540100.tar.gz

	startStep "sqlite3-54.1"
	tar -xf sqlite-autoconf-3540100.tar.gz; cd sqlite-autoconf-3540100
	
	./configure \
		--prefix=/usr \
		--enable-fts{4,5} \
		--disable-static \
		--disable-static-shell \
		--enable-column-metadata \
		--enable-dbstat \
		CPPFLAGS=" \
			-D SQLITE_ENABLE_UNLOCK_NOTIFY=1   \
			-D SQLITE_ENABLE_DBSTAT_VTAB=1     \
			-D SQLITE_SECURE_DELETE=1" 

	make $MAKEJOBS
	make install

	cd ..
	rm -rf sqlite-autoconf-3540100

# Added Lua-5.2.2 (2026-10-24)
# From https://www.lua.org/ftp/lua-5.2.2.tar.gz

	startStep lua-5.2.2
	tar -xf lua-5.2.2.tar.gz; cd lua-5.2.2

	# /usr/local => /usr in Makefile
	sed -ie 's#/usr/local#/usr#' Makefile

	make $MAKEJOBS linux MYCFLAGS="-fPIC"
	make install

	strip --strip-all /usr/bin/lua /usr/bin/luac
	strip --strip-unneeded /usr/lib/liblua.a

	cd ..
	rm -rf lua-5.2.2

# Added luasocket-3.1.0.tar.gz
# From https://github.com/lunarmodules/luasocket/archive/refs/tags/v3.1.0.tar.gz
#
#	startStep luasocket-3.1.0
#	tar -xf luasocket-3.1.0.tar.gz; cd luasocket-3.1.0
#
#	maybe next time


# Added Pod2mdoc-0.2
# From https://mandoc.bsd.lv/pod2mdoc/snapshots/pod2mdoc-0.2.tgz

	startStep pod2mdoc-0.2
	tar -xf pod2mdoc-0.2.tgz; cd pod2mdoc-0.2

	# There is no OHASH in system
	sed -ie 's#DHAVE_OHASH=1#DHAVE_OHASH=0#' Makefile

	make $MAKEJOBS

	strip --strip-all pod2mdoc
	cp pod2mdoc /usr/bin

	cd ..
	rm -rf pod2mdoc-0.2

# Added Vmtouch-1.3.1 (2026-10-24)
# From https://github.com/hoytech/vmtouch/archive/refs/tags/v1.3.1.tar.gz

	startStep vmtouch-1.3.1
	tar -xf vmtouch-1.3.1.tar.gz; cd vmtouch-1.3.1

	# Remove man compilationg using pos2man
	sed -ie 's#all: vmtouch vmtouch.8#all: vmtouch#' Makefile
	sed -ie 's#/usr/local#/sur#' Makefile

	make $MAKEJOBS

	# used pod2mdoc instead
	pod2mdoc -s 8 -n "System Manager's Manual" vmtouch.pod > vmtouch.8

	PREFIX=/usr make install

	strip --strip-all /usr/bin/vmtouch

	cd ..
	rm -rf vmtouch-1.3.1

# Added hoedown-3.0.7.tar.gz
# From https://github.com/hoedown/hoedown/archive/refs/tags/3.0.7.tar.gz

	startStep hoedown-3.0.7
	tar -xf hoedown-3.0.7.tar.gz; cd hoedown-3.0.7

        sed -i 's/-g -O3 -ansi/-O3 -std=c99/' Makefile
	sed -i 's@PREFIX = /usr/local@PREFIX = /usr@' Makefile

	make $MAKEJOBS
	
	strip --strip-unneeded libhoedown.a libhoedown.so.3
	strip --strip-all hoedown smartypants

	make install

	cd ..
	rm -rf hoedown-3.0.7

# Added iotop-1.33 (2026-12-02)
# From https://github.com/Tomas-M/iotop/releases/download/v1.33/iotop-1.33.tar.xz

	startStep iotop-1.33
	tar -xf iotop-1.33.tar.xz; cd iotop-1.33

	# Using CFLAGS to avoid soo many warnings.
	CFLAGS="-Os -Wall" make $MAKEJOBS
	make install

	cd ..
	rm -rf iotop-1.33

# Added libtree-3.1.1 (2026-12-02)
# From https://github.com/haampie/libtree/archive/refs/tags/v3.1.1.tar.gz

	startStep libtree-3.1.1
	tar -xf libtree-3.1.1.tar.gz; cd libtree-3.1.1

	sed -i 's#/usr/local#/usr#' Makefile
	make $MAKEJOBS
	strip --strip-all libtree
	make install

	cd ..
	rm -rf libtree-3.1.1

# Added tree-2.3.2 (2026-12-02)
# From https://github.com/Old-Man-Programmer/tree/archive/refs/tags/2.3.2.tar.gz

	startStep tree-2.3.2
	tar -xf tree-2.3.2.tar.gz; cd tree-2.3.2

	sed -i 's#/usr/local#/usr#' Makefile
	make $MAKEJOBS
	strip --strip-all tree
	make install

	cd ..
	rm -rf cd tree-2.3.2

# Added jo-1.9 (2026-12-02)
# From https://github.com/jpmens/jo/releases/download/1.9/jo-1.9.tar.gz

	startStep jo-1.9
	tar -xf jo-1.9.tar.gz; cd jo-1.9

	./configure --prefix=/usr
	make $MAKEJOBS
	ls -l
	strip --strip-all jo
	make install

	cd ..
	rm -rf cd jo-1.9

# Added duktape-2.7.0 (2026-12-02)
# from https://duktape.org/duktape-2.7.0.tar.xz

	startStep duktape-2.7.0
	tar -xf duktape-2.7.0.tar.xz; cd duktape-2.7.0

	make -f Makefile.cmdline
	strip --strip-all duk
	install -o root -g root -m 755 -s duk /usr/bin/

	cd ..
	rm -rf cd duktape-2.7.0

# Added pv-1.12.7 (2026-12-02)
# From https://www.ivarch.com/s/pv-1.12.7.tar.gz

	startStep pv-1.12.7
	tar -xf pv-1.12.7.tar.gz; cd pv-1.12.7

	sed -i 's#SUBDIRS = po#SUBDIRS =#' Makefile.in
	./configure --prefix=/usr --disable-nls
	make $MAKEJOBS
	strip --strip-all pv
	make install

	cd ..
	rm -rf cd pv-1.12.7

# Added ncdu-1.22 (2026-12-02)
# From https://dev.yorhel.nl/download/ncdu-1.22.tar.gz

	startStep ncdu-1.22
	tar -xf ncdu-1.22.tar.gz; cd ncdu-1.22

	./configure --prefix=/usr 
	make $MAKEJOBS
	strip --strip-all ncdu
	make install

	cd ..
	rm -rf ncdu-1.22

# Added hexedit-1.6 (2026-12-02)
# From https://github.com/pixel/hexedit/archive/refs/tags/1.6.tar.gz

	startStep hexedit-1.6
	tar -xf hexedit-1.6.tar.gz

	# hexedit depends on autoconf 
	# As we don'r have autoconf at this point (and will not have)
	# This package contains configue and config.h.in generated in another computer
	tar -xf hexedit-1.6-configure.tar.gz

	cd hexedit-1.6

	./configure --prefix=/usr
	make $MAKEJOBS
	strip --strip-all hexedit
	make install

	cd ..
	rm -rf hexedit-1.6

# Added Quickjs-2026-06-04
# From https://bellard.org/quickjs/quickjs-2026-06-04.tar.xz

	startStep quickjs-2026-06-04
	tar -xf quickjs-2026-06-04.tar.xz
	cd quickjs-2026-06-04

	PREFIX=/usr make 'CFLAGS_OPT=$(CFLAGS_SMALL)' qjs $MAKEJOBS

	# Production env gets only qjs
	strip --strip-all qjs
	install -m755 qjs /usr/bin

	cd ..
	rm -rf quickjs-2026-06-04

# Added Dwdiff-2.1.4 (2026-12-12)
# From wget https://distfiles.gentoo.org/distfiles/79/dwdiff-2.1.4.tar.bz2

	startStep dwdiff-2.1.4
	tar -xf dwdiff-2.1.4.tar.bz2
	cd dwdiff-2.1.4

	./configure --prefix=/usr --without-unicode --without-gettext
	sed -i '/UErrorCode error = U_ZERO_ERROR;/s/.*/#ifdef USE_UNICODE\n&\n#endif/' src/option.c
	make $MAKEJOBS
	strip --strip-all dwdiff
	make install

	# no docis
	rm -rf /usr/share/doc/dwdiff-2.1.4

	cd ..
	rm -rf dwdiff-2.1.4

# Added Difdef-1.0
# From https://github.com/Quuxplusone/difdef/archive/refs/tags/v1.0.tar.gz

	startStep difdef-1.0
	tar -xf difdef-1.0.tar.gz
	cd difdef-1.0

	sed -i 's/ -g / /' Makefile
	make $MAKEJOBS
	strip --strip-all difdef
	install -m755 difdef /usr/bin

	cd ..
	rm -rf difdef-1.0

############################################################################################
########## End of Packages Compilations

#
# devsetup
#

# Move in ablbench

	startStep Ablbench

	mkdir -pv /usr/share/abud
	cp -vf /devsetup/abench*.tar.gz /usr/share/abud

# Storage-startup

	startStep Storage-startup

	cp -vf /devsetup/devmount /etc/rc.d/init.d/devmount
	chmod a+x /etc/rc.d/init.d/devmount
	#Install, but does not activate (will be done in lfs.sh, just before cpio)
	#ln -s ../init.d/devmount /etc/rc.d/rc3.d/S99devmount

	cp -vf /devsetup/devsetup.sh /bin
	chmod a+x /bin/devsetup.sh

# Defaulit-localtime

	startStep Default-localtime
	# Install a default localtime
	cp -av /devsetup/default-localtime /etc/localtime

# Updated motd after toilet

	startStep "Update motd after toilet"

	mv /etc/motd /etc/motd.orig
	echo "" > /etc/motd
	toilet --gay -f slant "Welcome to abdLFS" -w 120 | sed -e 's/^/   /' >> /etc/motd
	tail -n +2 /etc/motd.orig >> /etc/motd

# Added
# sqshlabel

	startStep sqshlabel
	cd /devsetup
	gcc -o sqshlabel sqshlabel.c
	strip -s sqshlabel 
	mv sqshlabel /sbin


echo; echo "AbdLFS: $(date +%Y%m%d-%H%M%S) - Finished $LFSSCRIPTNAME"; echo

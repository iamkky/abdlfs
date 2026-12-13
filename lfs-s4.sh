#!/bin/sh

set +h
LFSSCRIPTNAME=${BASH_SOURCE[0]}
echo; echo "AbdLFS: $(date +%Y%m%d-%H%M%S) - Starting $LFSSCRIPTNAME"; echo

SYSTEM_ARCH=$(uname -m)

# Most large packages like Perl, Python, CMake, llvm and alike should no go into
# specific dir at /opt.
#
# Using general format /opt/<toolname><major version>
#
# Examples:
# Perl5 -> /opt/perl5
# Python3 -> /opt/python3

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
	echo ""
	echo "+---------------------------+"
	echo "|   ERROR: Error trapped!   |"
	echo "+---------------------------+"
	exit -1
}

trap error_trap ERR

export LC_ALL=C
export LANGUAGE=C

# Try to avoid building of nls (i18n) in building of gettext based packages
export LINGUAS=

export ABDLFS_PATCHS="/abdlfs/patchs"

check_system()
{
	find / -type f -print |
	egrep -v -e '^/sources|^/tools|^/dev|^/proc|^/sys' |
	while read fname; do cksum $fname; done
}

LD_LIBRARY_PATH=/lib:/usr/lib
export LD_LIBRARY_PATH

echo "#########################################################################"
echo "#####################          Delayed S2          ######################"
echo "#####################   Extensions for Dev Image   ######################"

cdir=/sources_dev
cd $cdir

# 6.42. Groff-1.20.1

	startStep groff-1.20.1
	tar -xzf groff-1.20.1.tar.gz; cd groff-1.20.1
	PAGE=A4 ./configure --prefix=/usr --disable-nls
	make $MAKEJOBS
	make docdir=/usr/share/doc/groff-1.20.1 install
	ln -sv eqn /usr/bin/geqn
	ln -sv tbl /usr/bin/gtbl
	cd $cdir; rm -rf groff-1.20.1

# 6.48. Man-DB-2.5.5

	startStep Man-DB-2.5.5
	tar -xzf man-db-2.5.5.tar.gz ; cd man-db-2.5.5

	patch -Np1 -i ../man-db-2.5.5-fix_testsuite-1.patch

	./configure --prefix=/usr --libexecdir=/usr/lib \
		--sysconfdir=/etc --disable-setuid \
		--with-browser=/usr/bin/lynx --with-vgrind=/usr/bin/vgrind \
		--with-grap=/usr/bin/grap
	
		make

	make install

	cd $cdir; rm -rf man-db-2.5.5

# Added dev /opt 
# Perl-5.10.0
# Upgraded to perl-5.20.3
# From https://www.cpan.org/src/5.0/perl-5.20.3.tar.gz

	startStep perl-5.20.3
	rm -f /usr/bin/perl
	mkdir -pv /opt/perl5

	PATH=$PATH:/opt/perl5/bin
	LD_LIBRARY_PATH=$LD_LIBRARY_PATH:/opt/perl5/lib
	export PATH LD_LIBRARY_PATH

	tar -xzf perl-5.20.3.tar.gz; cd perl-5.20.3

	#sed -i -e "s|BUILD_ZLIB\s*= True|BUILD_ZLIB = False|"           \
	#       -e "s|INCLUDE\s*= ./zlib-src|INCLUDE    = /usr/include|" \
	#       -e "s|LIB\s*= ./zlib-src|LIB        = /usr/lib|"         \
	#	ext/Compress/Raw/Zlib/config.in
	sh Configure -des \
		-Dprefix=/opt/perl5 \
		-A "append:ccflags=-Wno-unused-but-set-variable" \
		-Dpager="/usr/bin/less -isR" \
		-Doptimize="-Os" \
		-Uusethreads \
		-Uusemultiplicity \
		-Uuseshrplib \
		-Dman1dir=none \
		-Dman3dir=none \
		-Dnoextensions="Unicode/Collate Locale/Codes Locale/Maketext Math/BigInt Math/BigInt/FastCalc Math/BigFloat Math/BigRat Math/Complex Math/Trig DB_File GDBM_File NDBM_File ODBM_File SDBM_File Devel/Peek Devel/PPPort Benchmark"

	make $MAKEJOBS
	make install

	# No perl manuals/doc
	rm -rf /opt/perl5/man
	rm -rf /opt/perl5/lib/*/pod
	
	find /opt/perl5 -name libperl.a -delete
	find /opt/perl5 -name '*.so' -type f -exec strip --strip-unneeded {} \;
	strip --strip-all /opt/perl5/bin/perl

	# Links for usual #!/usr/bin/perl shebang, Abud
	rm -f /usr/bin/perl
	ln -s /opt/perl5/bin/perl /usr/bin/perl
	ln -s /opt/perl5/bin/perl /usr/bin/perl5

	cd $cdir; rm -rf perl-5.20.3

# Cpio-2.11

	startStep cpio-2.11
	tar -xzf cpio-2.11.tar.gz; cd cpio-2.11
	# Abud: glibc warning about gets 
	sed -i -e '/gets is a/d' gnu/stdio.in.h
	./configure --prefix=/usr
	make $MAKEJOBS
	make install
	cd $cdir; rm -rf cpio-2.11

# Subversion-1.6.16

	startStep 'apr-1.4.5 (required subversion-1.6.16)'
	tar -xzf apr-1.4.5.tar.gz ; cd apr-1.4.5
	./configure --prefix=/usr
	make $MAKEJOBS
	make install
	cd $cdir; rm -rf apr-1.4.5

	startStep 'apr-util-1.3.12 (required subversion-1.6.16)'
	tar -xzf apr-util-1.3.12.tar.gz ; cd apr-util-1.3.12
	./configure --prefix=/usr --with-apr=/usr
	make $MAKEJOBS
	make install
	cd $cdir; rm -rf apr-util-1.3.12

	startStep 'neon-0.29.6 (required subversion-1.6.16)' 
	tar -xzf neon-0.29.6.tar.gz ; cd neon-0.29.6
	./configure --prefix=/usr --disable-nls
	make $MAKEJOBS
	make install
	cd $cdir; rm -rf neon-0.29.6

# Left for future upgrade of subversion
# Added Serf-1.3.9
# From https://archive.apache.org/dist/serf/serf-1.3.9.tar.bz2
# Required by subversion-1.11.1
# Not added (requires SCons, that req python)

# From https://archive.apache.org/dist/subversion/subversion-1.10.8.tar.gz
# --with-lz4=internal e --with-utf8proc=internal

#	tar -xzf subversion-1.11.1.tar.gz ; cd subversion-1.11.1

#	# Addes sql amalgamation to svn
#	# From https://sqlite.org/2018/sqlite-amalgamation-3250300.zip
#	unzip ../sqlite-amalgamation-3250300.zip
#	mv sqlite-amalgamation-3250300 sqlite-amalgamation

#	./configure \
#		--prefix=/usr \
#		--with-sqlite="$PWD/sqlite-amalgamation" \
#		--with-lz4=internal \
#		--with-utf8proc=internal \
#		--disable-nls \
#		--disable-debug \
#		--disable-static \
#		--enable-shared

#	make $MAKEJOBS
#	make install
#	cd $cdir; rm -rf subversion-1.6.16

	startStep subversion-1.6.16

	tar -xzf subversion-1.6.16.tar.gz ; cd subversion-1.6.16

	# Adds sqlite3 amalgamation to svn.
	# To provide sqlite requested version and do not depend on system sqlite version
	# From http://www.sqlite.org/sqlite-amalgamation-3.6.13.tar.gz

	tar -xf ../sqlite-amalgamation-3.6.13.tar.gz
	mv sqlite-3.6.13 sqlite-amalgamation

	./configure \
		--prefix=/usr \
		--includedir=/tmp/svninclude \
		--disable-nls \
		--disable-debug \
		--disable-static \
		--enable-shared

	make $MAKEJOBS
	make install

	# Removing includes (not developing/embedding svn)
	rm -rf /tmp/svninclude

	cd $cdir; rm -rf subversion-1.6.16

# Added (20250125)
# msgfmt (required by git-2.33.8)

	startStep "msgfmt (from gettext-0.17)"

	tar -xf gettext-0.17.tar.gz; cd gettext-0.17
	cd gettext-tools
	./configure --prefix=/usr --disable-shared --disable-nls
	make -C gnulib-lib
	make -C src msgfmt
	cp -v src/msgfmt /usr/bin

	cd $cdir; rm -rf gettext-0.17


# Added (20250125)
# TCL8.5.7 (Required by git-2.33.8)

	# I changed compilation of git to include  --without-tcltk
	# So tcl is not required by git anymore, but I kept it in the build anyway

	startStep "tcl8.5.7-src.tar.gz"

	tar -xzf tcl8.5.7-src.tar.gz
	cd tcl8.5.7
	cd unix
	./configure --prefix=/usr --mandir=/tmp/tclman --disable-nls
	make $MAKEJOBS
	make install

	#chmod -v u+w $LFS/tools/lib/libtcl8.5.so
	ln -sv tclsh8.5 /usr/bin/tclsh

	# Needed for a future Expect install
	make install-private-headers

	# Remove man pages
	rm -rf /tmp/tclman

	# Remove messages (i18n)
	rm -rf /usr/lib/tcl8.5/msgs

	cd $cdir; rm -rf tcl8.5.7

# Added 20230812
# Git-2.1.0
# Upgraded
# Git-2.33.8 (2025-01-25)
# From https://www.kernel.org/pub/software/scm/git/git-2.33.8.tar.xz

	startStep git-2.33.8
	tar -xf git-2.33.8.tar.xz ; cd git-2.33.8

	sed -i "/BSD_SOURCE/d" git-compat-util.h

	# Size optimizatons for git. Git has some huge binaries!
	CFLAGS="-Os -g0 -fno-asynchronous-unwind-tables -fno-unwind-tables" ./configure --prefix=/usr --with-gitconfig=/etc/gitconfig --without-tcltk
	make \
		NO_GETTEXT=YesPlease \
		SKIP_DASHED_BUILT_INS=YesPlease \
		NO_PYTHON=YesPlease \
		$MAKEJOBS
	make \
		INSTALL_STRIP=-s \
		NO_GETTEXT=YesPlease \
		SKIP_DASHED_BUILT_INS=YesPlease \
		NO_PYTHON=YesPlease \
		install

	# Abud: striping binaries in /usr/libexec/git-core
	find /usr/libexec/git-core/ -type f -executable -exec file {} \; | grep ELF | cut -d ':' -f 1 | xargs -r strip --strip-all

	cd $cdir; rm -rf git-2.33.8

# CTAGS

	startStep ctags-5.8
	tar -xzf ctags-5.8.tar.gz ; cd ctags-5.8
	./configure --prefix=/usr
	make $MAKEJOBS
	make install
	cd $cdir; rm -rf ctags-5.8

# libxslt-1.1.20
# Upgraded to
# libxslt-1.1.33 (because libxml2-2.9.10)
# From https://download.gnome.org/sources/libxslt/1.1/libxslt-1.1.33.tar.xz

	startStep libxslt-1.1.33
	tar -xf libxslt-1.1.33.tar.xz; cd libxslt-1.1.33

	# xslt-1.1.20 configure uses wrong syntax for xml2-config
	# It calls "xml2-config --libs print"
	# There is not this "print" in usage... 
        # Doesn't break build for xml2-2.7.8, but breaks for xml2-2.9.14
	sed -i 's/--libs print/--libs/' configure

	./configure --prefix=/usr --disable-static
	make $MAKEJOBS
	make install
	cd $cdir; rm -rf libxslt-1.1.33

# 6.37.1 (LFS 7.6) - bc-1.06.95

	startStep bc-1.06.95
	tar -xjf bc-1.06.95.tar.bz2; cd bc-1.06.95 
	patch -Np1 -i ../bc-1.06.95-memory_leak-1.patch
	# no need for info
	sed -i -e 's/all-am: Makefile \$(INFO_DEPS) \$(MANS)/all-am: Makefile \$(MANS)/' \
		-e 's/install-data-am: install-info-am install-man/install-data-am: install-man/' doc/Makefile.in
	./configure --prefix=/usr --with-readline --mandir=/usr/share/man 
	make $MAKEJOBS
	make install
	cd $cdir; rm -rf bc-1.06.95

# Added dev
# Valgrind-3.18.1

	startStep valgrind-3.18.1
	tar -xf valgrind-3.18.1.tar.bz2; cd valgrind-3.18.1
	./configure --prefix=/usr
	make $MAKEJOBS
	make install
	find /usr/libexec/valgrind -executable -name '*-linux' -exec strip --strip-all {} \;
	cd $cdir; rm -rf valgrind-3.18.1

# Man-pages-5.10

	startStep man-pages-5.10
	tar -xzf man-pages-5.10.tar.gz; cd man-pages-5.10
	make install
	cd $cdir; rm -rf man-pages-5.10

# Added
# autoconf-2.69.tar.xz

	startStep autoconf-2.69
	tar -xf autoconf-2.69.tar.xz
	cd autoconf-2.69
	./configure --prefix=/usr
	make $MAKEJOBS
	make install
	cd $cdir; rm -rf autoconf-2.69

# Added
# automake-1.15.tar.xz
	
	startStep automake-1.15
	tar -xf automake-1.15.tar.xz
	cd automake-1.15
	./configure --prefix=/usr --docdir=/usr/share/doc/automake-1.15
	make $MAKEJOBS
	make install
	cd $cdir; rm -rf automake-1.15

echo
echo "#########################################################################"
echo "########################    EXTRA PACKAGES     ##########################"
echo

# Added dev
# Squashfs-4.4

	cd $cdir
	startStep squashfs4.4.tar.gz
	tar -xzf squashfs4.4.tar.gz; cd squashfs4.4
	cd squashfs-tools
	mv Makefile Makefile.orig
	sed -e 's@INSTALL_DIR = /usr/local/bin@INSTALL_DIR = /bin@' \
	    -e 's@#XZ_SUPPORT = 1@XZ_SUPPORT = 1@' \
	    Makefile.orig > Makefile
	make
	make install
	cd $cdir; rm -rf squashfs4.4

# Added dev
# Cdrtools-3.01 (mkisofs)

	cd $cdir
	startStep cdrtools-3.01
	tar -xjf cdrtools-3.01.tar.bz2; cd cdrtools-3.01
	make INS_BASE=/usr DEFMANBASE=cdrtools STRIPFLAGS=-s
	make INS_BASE=/usr DEFMANBASE=cdrtools STRIPFLAGS=-s install
	mkdir -pv /usr/share/man/man1
	mv /usr/cdrtools/man/man1/* /usr/share/man/man1/
	mkdir -pv /usr/share/man/man8
	mv /usr/cdrtools/man/man8/* /usr/share/man/man8/
	rm -rf /usr/cdrtools
	cd $cdir; rm -rf cdrtools-3.01

# libcgi-1.0

	cd $cdir
	startStep libcgi-1.0
	tar -xzf libcgi-1.0.tar.gz; cd libcgi-1.0
	if [ "$SYSTEM_ARCH" = "x86_64" ]; then
		CFLAGS=-fPIC ./configure --prefix=/usr
		CFLAGS=-fPIC make $MAKEJOBS
	else
		./configure --prefix=/usr
		make $MAKEJOBS
	fi
	make install
	cd ..; rm -rf libcgi-1.0

# swig-1.3.25

	cd $cdir
	startStep swig-1.3.25
	tar -xzf swig-1.3.25.tar.gz; cd swig-1.3.25
	./configure --prefix=/usr
	make $MAKEJOBS
	make install
	cd ..; rm -rf swig-1.3.25

# Nasm-2.08rc5

	cd $cdir
	startStep nasm-2.08rc5	
	tar -xzf nasm-2.08rc5.tar.gz; cd nasm-2.08rc5
	./configure --prefix=/usr
	make $MAKEJOBS
	make install
	cd ..; rm -rf nasm-2.08rc5

# Gdb-7.0
# Upgraded to
# Gdb-7.8.2

	cd $cdir
	startStep gdb-7.8.2
	tar -xzf gdb-7.8.2.tar.gz; cd gdb-7.8.2
	./configure --prefix=/usr --with-system-readline
	make $MAKEJOBS
	make install
	cd ..; rm -rf gdb-7.8.2

# Added
# Libelf-elfutils-0.165
# From https://sourceware.org/elfutils/ftp/0.165/elfutils-0.165.tar.bz2

	cd $cdir
	startStep elfutils-0.165
	tar -xf elfutils-0.165.tar.bz2
	cd elfutils-0.165
	./configure --prefix=/usr --disable-debuginfod
	make $MAKEJOBS
	make -C libelf install
	install -vm644 config/libelf.pc /usr/lib/pkgconfig
	rm /usr/lib/libelf.a
	cd ..; rm -rf elfutils-0.165

# Added
# Cminify-v3
# From https://codeberg.org/Jumping-Beaver/cminify/archive/v3.tar.gz

	cd $cdir
	startStep cminify-v3
	tar -xf cminify-v3.tar.gz
	cd cminify
	patch -p0 < "$ABDLFS_PATCHS"/cminify-webkit-moz-keyframes.patch
	make
	install -m 755 build/cminify /usr/bin
	cd ..; rm -rf cminify

# Added Quickjs-2026-06-04
# From https://bellard.org/quickjs/quickjs-2026-06-04.tar.xz

	startStep quickjs-2026-06-04
	tar -xf quickjs-2026-06-04.tar.xz
	cd quickjs-2026-06-04

	PREFIX=/usr make qjs $MAKEJOBS

	# Dev environment gets full QuiskJs
	PREFIX=/usr make install

	cd ..; rm -rf quickjs-2026-06-04

# Added dev /opt
# Python

	cd $cdir
	startStep Python-3.9.1

	PATH=$PATH:/opt/python3/bin
	LD_LIBRARY_PATH=$LD_LIBRARY_PATH:/opt/python3/lib
	export PATH LD_LIBRARY_PATH

	tar xf Python-3.9.1.tgz; cd Python-3.9.1
	./configure --prefix=/opt/python3
	make $MAKEJOBS

	make install

	# Removes python3.9 tests (/opt/python3/lib/python3.9/test)
	rm -rf /opt/python3/lib/python3.9/test

	# Removes python static lib used for embedding python in executables/libs
	rm -f /opt/python3/lib/python3.9/config-3.9-x86_64-linux-gnu/libpython3.9.a

	# Links for usual #!/usr/bin/perl shebang, Abud
	ln -s /opt/python3/bin/python3 /usr/bin/python
	ln -s /opt/python3/bin/python3 /usr/bin/python3

	## Updating /etc/man_db.conf
	#echo "MANDATORY_MANPATH /opt/python3/share/man" >> /etc/man_db.conf
	#echo "MANDB_MAP		/opt/python3/share/man	/var/cache/man" >> /etc/man_db.conf

	## Updating the /etc/profile
	#( echo
        #  echo "#included by AbdLFS step Python-3.9.1"
	#  echo "export PATH=\$PATH:/opt/python3/bin"
	#  echo "export LD_LIBRARY_PATH=\$LD_LIBRARY_PATH:/opt/python3/lib"
	#) >> /etc/profile

	cd ..; rm -rf Python-3.9.1


	# note:
	# --enable-optimizations appears to not worth time and risk
	# -> PGO  is a very complex technic que may yield a 10% speed gain for certain codes.
	# -> LTO  is a GCC optiomization technic that may worth in the future. But not now.
	#
	# Python is not in the critical path of anything in the system... So...
	#
	# https://gcc.gnu.org/onlinedocs/gccint/LTO-Overview.html
	# https://en.wikipedia.org/wiki/Profile-guided_optimization
	#
	# Abud

# Added httpd-2.4.71
# From https://archive.apache.org/dist/httpd/httpd-2.4.71.tar.bz2

	cd $cdir
	startStep httpd-2.4.71

	tar -xf httpd-2.4.71.tar.bz2; cd httpd-2.4.71

	groupadd -g 25 apache
	useradd -c "Apache Server" -d /var/apache2 -g apache -s /bin/false -u 25 apache

	sed -i \
		-e 's/^User daemon$/User apache/' \
		-e 's/^Group daemon$/Group apache/' \
		docs/conf/httpd.conf.in	

	cat >> config.layout <<'EOF'
<Layout AbdLFS>
    prefix:          /opt/apache2
    exec_prefix:     ${prefix}
    bindir:          ${exec_prefix}/bin
    sbindir:         ${exec_prefix}/bin
    libdir:          ${exec_prefix}/lib
    libexecdir:      ${exec_prefix}/modules
    includedir:      ${prefix}/include
    mandir:          ${prefix}/man
    datadir:         ${prefix}
    installbuilddir: ${prefix}/build
    errordir:        ${prefix}/error
    iconsdir:        ${prefix}/icons
    manualdir:       ${prefix}/manual
    sysconfdir:      /etc/apache2
    htdocsdir:       /var/apache2/htdocs
    cgidir:          /var/apache2/cgi
    logfiledir:      /var/apache2/logs
    runtimedir:      /var/apache2/logs
    localstatedir:   /var/apache2
    proxycachedir:   /var/apache2/proxy
</Layout>
EOF

	./configure \
		--enable-layout=AbdLFS \
		--enable-mpms-shared=all \
		--enable-mods-shared="all cgi" \
		--disable-lua \
		--disable-proxy-ajp \
		--disable-proxy-balancer \
		--disable-proxy-fcgi \
		--with-mpm=prefork \
		--with-apr=/usr/bin/apr-1-config \
		--with-apr-util=/usr/bin/apu-1-config \
		--enable-suexec=shared \
		--with-suexec-bin=/opt/apache2/bin/suexec \
		--with-suexec-caller=apache \
		--with-suexec-docroot=/var/apache2 \
		--with-suexec-uidmin=1000 \
		--with-suexec-userdir=public_html \
		--with-suexec-logfile=/var/apache2/logs/suexec.log

	make $MAKEJOBS
	make install

	rm -rf /opt/apache2/share
	rm -rf /opt/apache2/manual

	chown root:apache /opt/apache2/bin/suexec
	chmod 4750 /opt/apache2/bin/suexec

	chown -R apache:apache /var/apache2	

	cd ..; rm -rf httpd-2.4.71

# Add php-8.6.0
# From https://downloads.php.net/~windows/releases/archives/php-8.6.0-src.zip

	# Old GCC doesn't recognize several AVX-512 feature names like: avx512dq avx512cd avx512bw avx512vl avx512vbmi
	# Debian people provided a patch
	# https://sources.debian.org/data/main/p/php8.6/8.6.0-3/debian/patches/0040-Disable-avx-detection-with-gcc-6.patch 
	# But wasn't used in the end: because used php_cv_have_avx512=no php_cv_have_avx512vbmi=no 
	cd $cdir
	startStep php-8.6.0

	mkdir php-8.6.0; cd php-8.6.0
	unzip ../php-8.6.0-src.zip

	#patch  -p1 < 0040-Disable-avx-detection-with-gcc-6.patch

	# Disable ifunc because of old gcc
	sed -i '/^#if defined(HAVE_FUNC_ATTRIBUTE_IFUNC) &&/i #undef HAVE_FUNC_ATTRIBUTE_IFUNC\n' Zend/zend_portability.h

	# looks like my glibc does not have copy_file_range
	# my old GCC does not support all avx512 operation required

	CFLAGS="-O2" \
	php_cv_func_copy_file_range=no  \
	php_cv_have_avx512=no           \
	php_cv_have_avx512vbmi=no       \
	./configure \
		--prefix=/opt/php                    \
		--sysconfdir=/etc/php                \
		--localstatedir=/var/php             \
		--datadir=/opt/php/share             \
		--mandir=/opt/php/man                \
		--with-config-file-path=/etc/php     \
		--without-pear                       \
		--with-apxs2=/opt/apache2/bin/apxs   \
		--with-zlib                          \
		                                     \
		--enable-posix               \
		--with-iconv                 \
		--enable-bcmath              \
		--with-bz2                   \
		--enable-calendar            \
		--disable-dba                \
		--without-gdbm               \
		--with-gmp=shared            \
		--enable-ftp=shared          \
		--with-gettext               \
		--enable-mbstring            \
		--disable-mbregex            \
		--with-readline              \
		--enable-pdo                 \
		--with-pdo-mysql=mysqlnd     \
		--with-pdo-sqlite            \
		--enable-exif                \
		--enable-fileinfo=shared     \
		                             \
		--disable-sysvshm            \
		--disable-sysvsem            \
		--disable-sysvmsg            \
		                             \
		--disable-phpdbg             \
		--disable-cgi                \
		--disable-fpm 

	make $MAKEJOBS
	make install INSTALL_HEADERS=

	strip --strip-debug /opt/apache2/modules/libphp.so
	strip --strip-all   /opt/php/bin/php

	install -v -m644 php.ini-production /etc/php.ini

	cd ..; rm -rf php-8.6.0

# Added dev /opt
# Cmake-3.19.6

	cd $cdir
	startStep cmake-3.19.6

	PATH=$PATH:/opt/cmake3/bin
	LD_LIBRARY_PATH=$LD_LIBRARY_PATH:/opt/cmake3/lib
	export PATH LD_LIBRARY_PATH

	tar -xzf cmake-3.19.6.tar.gz; cd cmake-3.19.6
	./configure --prefix=/opt/cmake3  --mandir=/share/man --docdir=/share/doc/cmake-3.19.6
	make $MAKEJOBS
	make install

	## Updating /etc/man_db.conf
	#echo "MANDATORY_MANPATH                       /opt/cmake3/share/man" >> /etc/man_db.conf
	#echo "MANDATORY_MANPATH                       /opt/cmake3/man" >> /etc/man_db.conf
	#echo "MANDB_MAP		/opt/cmake3/share/man	/var/cache/man" >> /etc/man_db.conf
	#echo "MANDB_MAP		/opt/cmake3/man	/var/cache/man" >> /etc/man_db.conf

	## Updating the /etc/profile
	#( echo
        #  echo "#included by AbdLFS step cmake-3.19.6"
	#  echo "export PATH=\$PATH:/opt/cmake3/bin"
	#  echo "export LD_LIBRARY_PATH=\$LD_LIBRARY_PATH:/opt/cmake3/lib"
	#) >> /etc/profile

	cd ..; rm -rf cmake-3.19.6

# Added dev /opt
# Llvm-11.0.1

	cd $cdir
	startStep llvm-project-11.0.1

	# Don't know exactly why, but llvm build under x86_64 kernel aborted twice.
	# I think may be because of high memory usage. But not sure
	# And not up to reaseach now.
	#
	# llvm is not fundamental for a 64bits system, neither for 32bits under 64bits kernel
	#

	PATH=$PATH:/opt/llvm11/bin
	LD_LIBRARY_PATH=$LD_LIBRARY_PATH:/opt/llvm11/lib
	export PATH LD_LIBRARY_PATH

	tar -xJf llvm-project-11.0.1.src.tar.xz
	cd llvm-project-11.0.1.src
	mkdir build-llvm
	cd build-llvm/
	cmake -G 'Unix Makefiles' \
		-DLLVM_ENABLE_PROJECTS='clang;lld' \
		-DCMAKE_INSTALL_PREFIX=/opt/llvm11 \
		-DLLVM_TARGETS_TO_BUILD="WebAssembly;X86;ARM;Mips" \
		-DLLVM_BUILD_LLVM_DYLIB=on \
		-DLLVM_LINK_LLVM_DYLIB=on \
		-DCMAKE_BUILD_TYPE=Release \
		../llvm
	make $MAKEJOBS
	make install
	cd ..

	# No use for static llvm library set (it's for llvm based tools development).
	rm -rf /opt/llvm11/lib/*.a
	(
		cd /opt/llvm11/bin
		mkdir -pv /AbdLFSRemoved
		tar -cJf /AbdLFSRemoved/llvm-extras.tar.xz \
			bugpoint llvm-tblgen \
			llvm-xray obj2yaml \
			llvm-exegesis dsymutil \
			c-index-test
		rm -f bugpoint llvm-tblgen llvm-xray obj2yaml llvm-exegesis dsymutil c-index-test
	)

	## Updating /etc/man_db.conf
	#echo "MANDATORY_MANPATH                       /opt/llvm11/share/man" >> /etc/man_db.conf
	#echo "MANDB_MAP		/opt/llvm11/share/man	/var/cache/man" >> /etc/man_db.conf

	## Updating the /etc/profile
	#( echo
	#  echo "#included by AbdLFS step llvm-project-11.0.1"
	#  echo "export PATH=\$PATH:/opt/llvm11/bin"
	#  echo "export LD_LIBRARY_PATH=\$LD_LIBRARY_PATH:/opt/llvm11/lib"
	#) >> /etc/profile

	cd ..; rm -rf llvm-project-11.0.1.src

echo
echo "#########################################################################"
echo "########################  FINAL MINOR ADJUSTS  ##########################"
echo

	startStep "Add instructions to motd" 

	cat >> /etc/motd << "EOF"

   - AbdLFS (devmount) will autodetect and mount filesystem with label like
     abdlfs_st_<ID> at /storage/<ID> mount point in the system start up.

   - v2.1.5 news
      hoedown-3.0.7     jo-1.9         iotop-1.33
      libtree-3.1.1     tree-2.3.2     quickjs-2026-06-04
      duktape-2.7.0     pv-1.12.7      dwdiff-2.1.4
      hexedit-1.6       ncdu-1.22      difdef-1.0

   - v2.1.4 news
      figlet  toilet  apache2  php

   - v2.1.3 news
      sudo unzip tmux-3.7b lua-5.2.2 vmtouch pod2mdoc

   - v2.1.1 news
      jq

EOF

#####################
# /opt/extras
#

	#echo "MANDATORY_MANPATH		/opt/extras/share/man" >> /etc/man_db.conf
	#echo "MANDB_MAP			/opt/extras/share/man	/var/cache/man" >> /etc/man_db.conf


# SSHD-PermitRootLogin

	#startStep SSHD-PermitRootLogin
	# Enable root login via ssh
	#sed -i '1,$s/#PermitRootLogin.*prohibit-password/PermitRootLogin yes/'   /etc/ssh/sshd_config


echo; echo "AbdLFS: $(date +%Y%m%d-%H%M%S) - Finished $LFSSCRIPTNAME"; echo

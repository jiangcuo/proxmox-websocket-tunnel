include /usr/share/dpkg/default.mk
include /usr/share/rustc/architecture.mk

PACKAGE := proxmox-websocket-tunnel
ARCH := $(DEB_HOST_ARCH)

BUILDDIR ?= $(PACKAGE)-$(DEB_VERSION_UPSTREAM)

DEB=$(PACKAGE)_$(DEB_VERSION)_$(DEB_HOST_ARCH).deb
DSC=rust-$(PACKAGE)_$(DEB_VERSION).dsc

.PHONY: all
all: check

.PHONY: check
check:
	cargo test --all-features --target $(DEB_HOST_RUST_TYPE)

.PHONY: dinstall
dinstall: deb
	dpkg -i $(DEB)

$(BUILDDIR):
	rm -rf $@ $@.tmp
	mkdir $@.tmp
	debcargo package \
	    --config "$(PWD)/debian/debcargo.toml" \
	    --changelog-ready \
	    --no-overlay-write-back \
	    --directory "$@.tmp" \
	    "$(PACKAGE)" \
	    "$(DEB_VERSION_UPSTREAM)"
	cd $@.tmp; rm -f Cargo.lock debian/watch
	find $@.tmp/debian -name '*.hint' -delete
	cp --remove-destination $@.tmp/debian/control debian/control
	mv $@.tmp $@

.PHONY: dsc
dsc:
	rm -f $(DSC)
	$(MAKE) $(DSC)
	lintian $(DSC)

$(DSC): $(BUILDDIR)
	cd $(BUILDDIR); dpkg-buildpackage -S -uc -us

.PHONY: deb
deb: $(DEB)
$(DEB): $(BUILDDIR)
	cd $(BUILDDIR); dpkg-buildpackage -b -uc -us -a$(ARCH)
	lintian $(DEB)

.PHONY: clean
clean:
	rm -rf $(PACKAGE)-[0-9]*/ *.deb *.dsc *.build *.buildinfo *.changes *.tar.?z
	cargo clean

.PHONY: upload
upload: UPLOAD_DIST ?= $(DEB_DISTRIBUTION)
upload: $(DEB)
	tar cf - $(DEB) |ssh -X repoman@repo.proxmox.com -- upload --product pve --dist $(UPLOAD_DIST) --arch $(ARCH)

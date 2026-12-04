# Local preview of the theme with a test store.
#
#   make preview FORGE=/path/to/forge   build the test store and serve it
#   make check FORGE=/path/to/forge     build it and check the pages
#
# Needs Ruby with Bundler (`bundle install` once) and a forge binary with
# `forge store export`.

FORGE ?= forge
WORK ?= .preview
PORT ?= 4000

export FORGE

.PHONY: fixtures build check preview clean

fixtures:
	test/make-fixtures.sh $(WORK)

build: fixtures
	WORK_DIR=$(WORK)/work scripts/build-site.sh $(WORK)/site $(WORK)/_site

check: build
	python3 test/check-site.py $(WORK)/_site

preview: build
	@echo "Serving http://127.0.0.1:$(PORT)/"
	python3 -m http.server $(PORT) --bind 127.0.0.1 --directory $(WORK)/_site

clean:
	rm -rf $(WORK)

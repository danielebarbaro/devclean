.PHONY: lint test check

lint:
	shellcheck bin/devclean bin/git-landed bin/git-landed-all install.sh

test:
	bats test

check: lint test

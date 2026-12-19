CASE ?= --case ledger demos/cancellation/requirements.spec
SPEC ?= demos/delivery/requirements.spec

.PHONY: demo formspec describe verify prove

demo:
	bazel build //:formspec //demos:decisions
	@echo "Rattle checked the implementation contracts and AnTT theorems"
	@mkdir -p demos/build
	@set -eu; \
	: > demos/build/Lib.antt; \
	: > demos/build/rattle.txt; \
	: > demos/build/assumptions.txt; \
	for file in demos/*/requirements.spec; do \
		suite=$${file%/*}; suite=$${suite#demos/}; \
		bazel-bin/formspec --describe "$$file" > "demos/build/$$suite.json"; \
		bazel-bin/formspec --list-cases "$$file" > "demos/build/$$suite.cases"; \
		test -s "demos/build/$$suite.cases"; \
		while read -r row assumption arguments; do \
			module=$${suite}_$$row; set --; \
			if test "$$assumption" != "-"; then \
				module=$${module}_assuming_$$assumption; set -- --assume "$$assumption"; \
			fi; \
			bazel-bin/formspec --case "$$row" "$$@" --emit-antt "demos/build/$$module.antt" \
				"$$file" > "demos/build/$$module.txt"; \
			echo "pub mod $$module" >> demos/build/Lib.antt; \
			read -r question status < "demos/build/$$module.txt"; \
			if test "$$assumption" = "-"; then \
				result=$$(bazel-bin/demos/decisions "$$suite" $$arguments); \
				echo "$$suite/$$row $$result" >> demos/build/rattle.txt; \
				echo "$$suite/$$row $$status"; \
			else \
				echo "$$suite/$$row assuming $$assumption $$status" >> demos/build/assumptions.txt; \
			fi; \
		done < "demos/build/$$suite.cases"; \
	done > demos/build/formspec.txt
	@set -eu; cache=$$(mktemp -d); trap 'rm -rf "$$cache"' EXIT; \
	ANTT_CACHE_DIR="$$cache" antt check demos/build > demos/build/check.log 2>&1 \
		|| { cat demos/build/check.log; exit 1; }; \
	antt-core --kernel both --allow-native-ext nat "$$cache" >> demos/build/check.log 2>&1 \
		|| { cat demos/build/check.log; exit 1; }
	@echo "AnTT and both AnTT Core kernels accepted the scenario certificates"
	@diff -u demos/build/formspec.txt demos/build/rattle.txt
	@echo "FormSpec and Rattle agree on every case"
	@cat demos/build/rattle.txt demos/build/assumptions.txt

formspec:
	@bazel build //:formspec >&2

describe: formspec
	@bazel-bin/formspec --describe $(SPEC)

prove: formspec
	@mkdir -p build
	bazel-bin/formspec --emit-contract build/Lib.antt $(SPEC)
	antt check --no-cache build/Lib.antt

verify: formspec
	@mkdir -p build
	@bazel-bin/formspec --emit-antt build/Lib.antt $(CASE) > build/report.txt
	antt check --no-cache build/Lib.antt
	@cat build/report.txt

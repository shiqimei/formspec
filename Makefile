CASE ?= --case ledger demos/cancellation/requirements.spec
SPEC ?= demos/delivery/requirements.spec
DEFINITION ?= src/formspec.spec

.PHONY: demo bootstrap formspec describe verify prove

define check_project
	@set -eu; cache=$$(mktemp -d); trap 'rm -rf "$$cache"' EXIT; \
	ANTT_CACHE_DIR="$$cache" antt check $(1)/build > $(1)/build/check.log 2>&1 \
		|| { cat $(1)/build/check.log; exit 1; }; \
	antt-core --kernel both --allow-native-ext nat "$$cache" >> $(1)/build/check.log 2>&1 \
		|| { cat $(1)/build/check.log; exit 1; }
endef

demo: bootstrap
	bazel build //demos:decisions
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
	$(call check_project,demos)
	@echo "AnTT and both AnTT Core kernels accepted the scenario certificates"
	@diff -u demos/build/formspec.txt demos/build/rattle.txt
	@echo "FormSpec and Rattle agree on every case"
	@cat demos/build/rattle.txt demos/build/assumptions.txt

formspec:
	@bazel build //:formspec >&2

bootstrap: formspec
	@mkdir -p build bootstrap/build
	@set -eu; cli=bazel-bin/formspec; work=$$(mktemp -d); trap 'rm -rf "$$work"' EXIT; \
	$$cli --bootstrap "$(DEFINITION)" > "$$work/stage1.spec"; \
	$$cli --language "$$work/stage1.spec" --bootstrap "$$work/stage1.spec" > "$$work/stage2.spec"; \
	cmp "$$work/stage1.spec" "$$work/stage2.spec"; \
	$$cli --language "$$work/stage2.spec" --describe "$(DEFINITION)" > build/formspec.json; \
	$$cli --language "$$work/stage2.spec" --emit-contract bootstrap/build/Language.antt "$(DEFINITION)"; \
	$$cli --emit-contract "$$work/original.antt" "$(DEFINITION)"; \
	cmp "$$work/original.antt" bootstrap/build/Language.antt; \
	echo "FormSpec reproduced its language definition and AnTT contract"; \
	echo "pub mod Language" > bootstrap/build/Lib.antt; \
	$$cli --language "$$work/stage2.spec" --list-cases "$(DEFINITION)" > "$$work/formspec.cases"; \
	test -s "$$work/formspec.cases"; \
	while read -r name rest; do \
		$$cli --language "$$work/stage2.spec" --case "$$name" \
			--emit-antt "bootstrap/build/$$name.antt" "$(DEFINITION)" > "bootstrap/build/$$name.txt"; \
		echo "pub mod $$name" >> bootstrap/build/Lib.antt; \
		echo "formspec/$$name $$(cat "bootstrap/build/$$name.txt")"; \
	done < "$$work/formspec.cases"; \
	for file in demos/*/*.spec; do \
		$$cli "$$file" > "$$work/expected.txt"; \
		$$cli --language "$$work/stage2.spec" "$$file" > "$$work/actual.txt"; \
		cmp "$$work/expected.txt" "$$work/actual.txt"; \
	done; \
	cp "$$work/stage1.spec" "$$work/stage2.spec" build/
	$(call check_project,bootstrap)
	@echo "AnTT and both AnTT Core kernels accepted the language and its cases"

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

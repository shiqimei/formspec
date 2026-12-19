LEDGER := demos/cancellation/policy.form demos/cancellation/cases/ledger.form
CASE ?= $(LEDGER)

.PHONY: demo formspec verify

demo:
	bazel build //:formspec //demos:decisions
	@echo "Rattle checked the implementation contracts and AnTT theorems"
	@mkdir -p demos/build
	@bazel-bin/demos/decisions > demos/build/rattle.txt
	@set -eu; \
	: > demos/build/Lib.antt; \
	for file in demos/*/cases/*.form; do \
		directory=$${file%/cases/*}; row=$${file##*/}; \
		suite=$${directory#demos/}; row=$${row%.form}; \
		module=$${suite}_$$row; \
		bazel-bin/formspec --emit-antt "demos/build/$$module.antt" \
			"$$directory/policy.form" "$$file" > "demos/build/$$module.txt"; \
		echo "pub mod $$module" >> demos/build/Lib.antt; \
		read -r question status < "demos/build/$$module.txt"; \
		printf '%s/%s %s\n' "$$suite" "$$row" "$$status"; \
	done > demos/build/formspec.txt
	@bazel-bin/formspec --assume complete_ledger --emit-antt demos/build/assumed.antt \
		$(LEDGER) > demos/build/assumed.txt
	@echo 'pub mod assumed' >> demos/build/Lib.antt
	@set -eu; cache=$$(mktemp -d); trap 'rm -rf "$$cache"' EXIT; \
	ANTT_CACHE_DIR="$$cache" antt check demos/build > demos/build/check.log 2>&1 \
		|| { cat demos/build/check.log; exit 1; }; \
	antt-core --kernel both "$$cache" >> demos/build/check.log 2>&1 \
		|| { cat demos/build/check.log; exit 1; }
	@echo "AnTT and both AnTT Core kernels accepted the scenario certificates"
	@sort demos/build/rattle.txt > demos/build/rattle.sorted
	@sort demos/build/formspec.txt > demos/build/formspec.sorted
	@diff -u demos/build/formspec.sorted demos/build/rattle.sorted
	@echo "FormSpec and Rattle agree on every case"
	@cat demos/build/rattle.txt
	@grep -Fxq 'can_cancel: unknown' demos/build/cancellation_ledger.txt
	@grep -Fxq 'can_cancel: supported' demos/build/assumed.txt
	@echo "Assuming complete_ledger changes cancellation/ledger from unknown to supported"

formspec:
	bazel build //:formspec

verify: formspec
	@mkdir -p build
	@bazel-bin/formspec --emit-antt build/Lib.antt $(CASE) > build/report.txt
	antt check --no-cache build/Lib.antt
	@cat build/report.txt

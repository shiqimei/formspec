CASE ?= --case ledger demos/cancellation/requirements.spec
SPEC ?= demos/delivery/requirements.spec
DEFINITION ?= src/formspec.spec

.PHONY: demo bootstrap formspec describe verify prove preservation

define input_binding
bind_input() { \
	directory=$$1; library=$$2; unit=$$3; operation=$$4; shift 4; \
	case "$$operation" in \
		--emit-contract) general=true; booleans=true;; \
		--emit-antt) general=false; booleans='true, false';; \
		*) exit 1;; \
	esac; \
	printf 'pub mod %s\npub mod %sProof\npub mod %sInput\n' "$$unit" "$$unit" "$$unit" >> "$$directory/Lib.antt"; \
	{ \
		printf 'use %s.%sProof as Proof\n' "$$library" "$$unit"; \
		printf 'use Preservation.Source as Source\nuse Preservation.Evidence as Evidence\nuse Preservation.Compiler as Compiler\n'; \
		printf 'from std.Bool use %s\nfrom std.Path use refl, ◌≡◌\n\n' "$$booleans"; \
		printf 'pub certificate : (Source.originals Proof.source Source.no_files ≡ '; \
		closing=; selection=; choices=; end_choices=; \
		while test "$$#" -gt 0; do \
			case "$$1" in \
				--case) shift; selection=$$1;; \
				--assume) shift; choices="$$choices(Evidence.key \"$$1\" "; end_choices=")$$end_choices";; \
				--language) shift;; \
				*) printf '(Source.document "'; \
				   LC_ALL=C sed -z 's/\\/\\\\/g;s/"/\\"/g;s/\n/\\n/g;s/\r/\\r/g;s/\t/\\t/g' "$$1"; \
				   printf '" '; closing=")$$closing";; \
			esac; shift; \
		done; \
		printf 'Source.no_files%s) ×\n    (Proof.chosen ≡ "%s") ×\n' "$$closing" "$$selection"; \
		printf '    (Proof.assumptions ≡ %sEvidence.none%s) ×\n' "$$choices" "$$end_choices"; \
		printf '    (Compiler.requested Proof.source %s Proof.chosen Proof.artifact ≡ true) ×\n' "$$general"; \
		printf '    Compiler.Preserves Proof.source Proof.chosen Proof.assumptions Proof.artifact\n'; \
		printf 'certificate = (refl, refl, refl, refl, Proof.preservation)\n'; \
	} > "$$directory/$${unit}Input.antt"; \
}
endef

define check_project
	@set -eu; cache=$$(mktemp -d); trap 'rm -rf "$$cache"' EXIT; \
	ANTT_CACHE_DIR="$$cache" antt check $(1)/build > $(1)/build/check.log 2>&1 \
		|| { cat $(1)/build/check.log; exit 1; }; \
	antt-core --kernel both --allow-native-ext nat,char,string "$$cache" >> $(1)/build/check.log 2>&1 \
		|| { cat $(1)/build/check.log; exit 1; }; \
	echo "AnTT and both Core kernels checked $(1)/build including semantic preservation"
endef

demo: bootstrap
	bazel build //demos:decisions
	@echo "Rattle checked the implementation contracts and AnTT theorems"
	@mkdir -p demos/build
	@set -eu; $(input_binding); \
	: > demos/build/Lib.antt; \
	: > demos/build/rattle.txt; \
	: > demos/build/assumptions.txt; \
	for name in Cancellation Delivery Release; do \
		suite=$$(printf '%s' "$$name" | tr '[:upper:]' '[:lower:]'); \
		bazel-bin/formspec --preservation Demos --emit-contract "demos/build/$$name.antt" "demos/$$suite/requirements.spec"; \
		cmp "demos/build/$$name.antt" "bazel-bin/demos/specs/$$name.antt"; \
		bind_input demos/build Demos "$$name" --emit-contract "demos/$$suite/requirements.spec"; \
	done; \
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
			bazel-bin/formspec --preservation Demos --case "$$row" "$$@" --emit-antt "demos/build/$$module.antt" \
				"$$file" > "demos/build/$$module.txt"; \
			bind_input demos/build Demos "$$module" --emit-antt --case "$$row" "$$@" "$$file"; \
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
	@diff -u demos/build/formspec.txt demos/build/rattle.txt
	@echo "FormSpec and Rattle agree on every case"
	@cat demos/build/rattle.txt demos/build/assumptions.txt

formspec:
	@bazel build //:formspec >&2

bootstrap: formspec
	@mkdir -p build bootstrap/build
	@set -eu; $(input_binding); cli=bazel-bin/formspec; work=$$(mktemp -d); trap 'rm -rf "$$work"' EXIT; \
	$$cli --bootstrap "$(DEFINITION)" > "$$work/stage1.spec"; \
	$$cli --language "$$work/stage1.spec" --bootstrap "$$work/stage1.spec" > "$$work/stage2.spec"; \
	cmp "$$work/stage1.spec" "$$work/stage2.spec"; \
	$$cli --language "$$work/stage2.spec" --describe "$(DEFINITION)" > build/formspec.json; \
	$$cli --language "$$work/stage2.spec" --preservation Bootstrap --emit-contract bootstrap/build/Language.antt "$(DEFINITION)"; \
	$$cli --emit-contract "$$work/original.antt" "$(DEFINITION)"; \
	cmp "$$work/original.antt" bootstrap/build/Language.antt; \
	$$cli --language "$$work/stage2.spec" --preservation Bootstrap --emit-contract bootstrap/build/Regenerated.antt "$$work/stage2.spec"; \
	cmp bootstrap/build/Regenerated.antt bootstrap/build/Language.antt; \
	cp bootstrap/Equivalence.antt bootstrap/build/Equivalence.antt; \
	echo "FormSpec reproduced its language definition and AnTT contract"; \
	echo 'pub mod Equivalence' > bootstrap/build/Lib.antt; \
	bind_input bootstrap/build Bootstrap Language --emit-contract "$(DEFINITION)"; \
	bind_input bootstrap/build Bootstrap Regenerated --emit-contract "$$work/stage2.spec"; \
	$$cli --language "$$work/stage2.spec" --list-cases "$(DEFINITION)" > "$$work/formspec.cases"; \
	test -s "$$work/formspec.cases"; \
	while read -r name rest; do \
		$$cli --language "$$work/stage2.spec" --preservation Bootstrap --case "$$name" \
			--emit-antt "bootstrap/build/$$name.antt" "$(DEFINITION)" > "bootstrap/build/$$name.txt"; \
		bind_input bootstrap/build Bootstrap "$$name" --emit-antt --case "$$name" "$(DEFINITION)"; \
		echo "formspec/$$name $$(cat "bootstrap/build/$$name.txt")"; \
	done < "$$work/formspec.cases"; \
	for file in demos/*/*.spec; do \
		$$cli "$$file" > "$$work/expected.txt"; \
		$$cli --language "$$work/stage2.spec" "$$file" > "$$work/actual.txt"; \
		cmp "$$work/expected.txt" "$$work/actual.txt"; \
	done; \
	cp "$$work/stage1.spec" "$$work/stage2.spec" build/
	$(call check_project,bootstrap)

describe: formspec
	@bazel-bin/formspec --describe $(SPEC)

prove verify: formspec
	@mkdir -p build checks/build
	@set -eu; $(input_binding); : > checks/build/Lib.antt; \
	if test "$@" = prove; then \
		bazel-bin/formspec --preservation Checks --emit-contract checks/build/Target.antt $(SPEC); \
		bind_input checks/build Checks Target --emit-contract $(SPEC); \
	else \
		bazel-bin/formspec --preservation Checks --emit-antt checks/build/Target.antt $(CASE) > build/report.txt; \
		bind_input checks/build Checks Target --emit-antt $(CASE); \
	fi
	$(call check_project,checks)
	@cp checks/build/Target.antt build/Lib.antt
	@if test "$@" = verify; then cat build/report.txt; fi

preservation: demo
	@set -eu; $(input_binding); work=$$(mktemp -d ./.validation.XXXXXX); trap 'rm -rf "$$work"' EXIT; \
	cp checks/antt-project.json "$$work"; mkdir "$$work/build"; \
	target="$$work/build/Target.antt"; proof="$$work/build/TargetProof.antt"; \
	export ANTT_CACHE_DIR="$$PWD/$$work/cache"; \
	check_translation() { \
		operation=$$1; shift; \
		bazel-bin/formspec --preservation Checks "$$operation" "$$target" "$$@" > "$$work/report.txt"; \
		: > "$$work/build/Lib.antt"; bind_input "$$work/build" Checks Target "$$operation" "$$@"; \
		antt check "$$work/build" > "$$work/check.log" 2>&1 || { cat "$$work/check.log"; exit 1; }; \
		cp "$$target" "$$work/original.antt"; cp "$$proof" "$$work/originalProof.antt"; \
	}; \
	reject_mutation() { \
		antt check "$$target" > "$$work/target.log" 2>&1 || { cat "$$work/target.log"; exit 1; }; \
		if antt check "$${3:-$$proof}" > "$$work/rejected.log" 2>&1; then \
			echo "Accepted a faulty translation: $$1" >&2; exit 1; \
		else test "$$?" = 1 || { cat "$$work/rejected.log"; exit 1; }; fi; \
		grep -q "$$2" "$$work/rejected.log" || { cat "$$work/rejected.log"; exit 1; }; \
		echo "Rejected $$1"; \
		cp "$$work/original.antt" "$$target"; cp "$$work/originalProof.antt" "$$proof"; \
	}; \
	check_translation --emit-antt --case exact checks/threshold.spec; \
	sed 's/limit: 10/limit: 11/' "$$work/build/TargetInput.antt" > "$$work/input"; \
	mv "$$work/input" "$$work/build/TargetInput.antt"; \
	reject_mutation 'a valid proof for a different file' 'certificate' "$$work/build/TargetInput.antt"; \
	check_translation --emit-antt --case unsupported checks/cycle.spec; \
	check_translation --emit-antt --case unsupported --assume start --assume dispute checks/cycle.spec; \
	bazel-bin/formspec --emit-antt "$$target" --case unsupported checks/cycle.spec > /dev/null; \
	reject_mutation 'a certificate for different assumptions' 'embed\|models'; \
	check_translation --emit-contract checks/threshold.spec; \
	sed '/^pub preservation /,$$d' "$$work/originalProof.antt" > "$$proof"; \
	reject_mutation 'a missing preservation theorem' 'preservation' "$$work/build/TargetInput.antt"; \
	sed 's/leb arg_weight arg_limit/leb arg_limit arg_weight/' "$$work/original.antt" > "$$target"; \
	reject_mutation 'a reversed comparison' 'checked'; \
	sed 's/Bool, not/Bool, false, not/;s/arg_sealed : Bool = true/arg_sealed : Bool = false/' "$$work/original.antt" > "$$target"; \
	reject_mutation 'a different valid witness' 'checked'; \
	sed 's/Expr.at_most/Expr.at_least/' "$$work/originalProof.antt" > "$$proof"; \
	reject_mutation 'an altered source tree' 'parsed'; \
	check_translation --emit-contract demos/release/requirements.spec; \
	sed 's/derive_pos_may_deploy inputs, derive_neg_may_deploy inputs/derive_neg_may_deploy inputs, derive_pos_may_deploy inputs/' "$$work/original.antt" > "$$target"; \
	reject_mutation 'swapped answer signs' 'derive_may_deploy'

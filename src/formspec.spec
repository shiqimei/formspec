spec FormSpec {
    description "Define the concrete syntax, static judgments, evaluation and proof obligations of FormSpec."

    # The lexical alphabet and the grammar notation used in this file.
    token trivia { (Whitespace | "#" (!"\n" Any)*)+ }
    token name { Letter (Letter | Digit | "_")* }
    token natural { Digit+ !(Letter | "_") }
    token escape { "\\" ("\"" | "\\" | "n" | "r" | "t") }
    token quoted { "\"" (escape | !("\"" | "\\" | "\n" | "\r") Any)* "\"" }
    token source { "|" (!("\n" | "\r") Any)+ }

    syntax document { wrapped | declaration* }
    syntax wrapped { "spec" name "{" (description | declaration)* "}" }
    syntax declaration { production | meaning | intent | assumption | inquiry | implementation | quantity | entity | predicate | theorem | input | question | fact | rule | suggestion | scenario }
    syntax production { ("token" | "syntax") name "{" choice "}" }
    syntax choice { sequence ("|" sequence)* }
    syntax sequence { piece+ }
    syntax piece { "!"? atom ("?" | "*" | "+")? }
    syntax atom { name | quoted | "(" choice ")" }
    syntax meaning { "meaning" ("common" | "typed" | "evidence") name quoted }
    syntax description { "description" quoted }

    # Reviewed requirements and their links to executable decisions.
    syntax origin { "origin" quoted }
    syntax review_state { "proposed" | "confirmed" }
    syntax formal { "formal" name }
    syntax dependency { "requires" name }
    syntax intent { "intent" name "{" description origin? "status" review_state formal? dependency* witness* "}" }
    syntax assumption { "assumption" name "{" description origin? "status" review_state "}" }
    syntax inquiry { "question" name "{" description origin? "status" resolution "}" }
    syntax resolution { "open" | "resolved" "answer" quoted }
    syntax implementation { "implements" name "by" name }

    # Typed declarations and the binding structure of expressions.
    syntax quantity { "type" name "=" "Nat" "{" (description | unit | currency)* "}" }
    syntax unit { "unit" quoted }
    syntax currency { "currency" quoted }
    syntax entity { "entity" name "{" description? (binding ","?)+ "}" }
    syntax binding { name ":" name description? }
    syntax predicate { "predicate" name "(" binding ("," binding)* ")" "{" description? expression "}" }
    syntax theorem { "theorem" name "{" description? statement witness* "}" }
    syntax statement { quantifier* expression }
    syntax quantifier { ("forall" | "exists") binding "," }
    syntax witness { "witness" expression }
    syntax expression { disjunction ("->" expression)? }
    syntax disjunction { conjunction ("|" conjunction)* }
    syntax conjunction { comparison ("&" comparison)* }
    syntax comparison { unary (("==" | "!=" | "<=" | ">=" | "<" | ">") unary)* }
    syntax unary { "!" unary | projection }
    syntax projection { primary ("." name)* }
    syntax primary { group | boolean | natural | call | record | name }
    syntax group { "(" expression ")" }
    syntax boolean { "true" | "false" }
    syntax call { name "(" arguments ")" }
    syntax arguments { expression ("," expression)* }
    syntax record { name "{" assignment ("," assignment)* ","? "}" }
    syntax assignment { name ":" expression }

    # Signed claims, questions and isolated scenarios.
    syntax input { "input" literal description? }
    syntax literal { "!"? name }
    syntax fact { "fact" name ":" literal source }
    syntax rule { "rule" name ":" premises literal source }
    syntax suggestion { "suggest" name ":" premises? literal source }
    syntax premises { literal ("&" literal)* "->" }
    syntax question { "ask" name description? }
    syntax scenario { "case" name "{" (description | given | fact | suggestion | expectation)* "}" }
    syntax given { "given" arguments }
    syntax expectation { "expect" outcome ("assuming" name)? }
    syntax outcome { "supported" | "opposed" | "unknown" | "conflict" }

    meaning common document "One optional spec wrapper per file. Compose files in order in one namespace. Keep each header and its description."
    meaning common name "Case-sensitive ASCII identifiers start with a letter. Later characters may include digits and underscores."
    meaning common trivia "Ignore whitespace and # through the end of the line between syntax symbols. Strings and evidence sources retain their contents."
    meaning common quoted "Double quotes enclose nonempty text. Metadata cannot be blank. Escapes are quote, backslash, n, r and t. Strings cannot cross lines."
    meaning common token "Match contiguous characters. Letter and Digit are ASCII. Whitespace matches one whitespace character and Any one Unicode scalar."
    meaning common syntax "Start at document and consume the entire file. Skip trivia before each syntax symbol. A literal word matches a whole name. The tokens trivia and name must consume input."
    meaning common production "Names are unique. Resolve forward references. Tokens can reference only tokens and character classes. Syntax can reference tokens and syntax. Disallow left recursion and repetition of nullable expressions."
    meaning common choice "Match sequences from left to right. The first successful alternative wins. Parentheses group alternatives. Quoted atoms match literal text."
    meaning common piece "A suffix ? means optional, * means zero or more and + means one or more. Repetition is greedy. Prefix ! tests failure without consuming input. Group a modified atom before applying !."
    meaning common nullable "A sequence can be empty when all pieces can be empty. A choice can be empty when any sequence can be empty. Start with no nullable rules and propagate until stable. Treat lookahead as potentially empty."
    meaning common recursion "Draw an edge to every rule that can be called before consuming input. Reject cycles in this graph, including those through optional prefixes and lookahead."
    meaning common bootstrap "Read the definition with its own productions. Regenerate the same normalized productions, meanings and declarations and the same AnTT contract."
    meaning common meaning "Attach one explanation per model and name. Common explanations apply to both models."
    meaning common description "Context for human review. The formal expressions determine the result. Each item has at most one description."
    meaning common ask "The decision to evaluate in each independent case. Repeated questions share a name and at most one description."
    meaning common case "Names are unique across files. Each case needs a question and one default expectation. Cases never share local evidence."
    meaning common expect "An assertion about the first question. It supplies no evidence. An assuming entry applies only to that single local suggestion."
    meaning common composition "A typed program has at most one question and no evidence declarations. Extra top-level facts in a multi-file exploration suspend case assertions."
    meaning common intent "Record a requirement ID, its human meaning, optional origin and review status. A proposed intent or missing formal predicate leaves a gap. Review IDs are unique across files."
    meaning common assumption "A premise about the environment. Confirmation records human review only. It supplies no logical axiom or evidence."
    meaning common requires "Attach an assumption ID to an intent. A missing or proposed assumption blocks readiness. Dependencies flow through the reference predicate call graph."
    meaning common question "Track a design question as open or resolved with a written answer. This is separate from the executable ask query."
    meaning common baseline "Pass an independently reviewed spec first with check --baseline. Keep intent and reference definitions there and implementations in the other files. Check coverage against the named intents."
    meaning typed formal "Name a reference predicate. Supply one witness per parameter for an existential reachability proof. A reachable predicate can still be redundant in a decision."
    meaning typed implements "Link an intent to a distinct decision with the same parameter types. Check implementation implies reference for soundness and reference implies implementation for completeness. Every intent must be used by a linked reference."

    meaning typed Bool "A known truth value. True supports the question and false opposes it."
    meaning typed Nat "A nonnegative integer. Literals fit u64 and take their type from context. Numeric types lower to unbounded natural numbers in AnTT."
    meaning typed type "A named Nat is nominal. Attributes occur at most once. Currency requires a unit and three uppercase ASCII letters. Units imply no conversion. Implicit Money counts cents."
    meaning typed declaration "Declare before use. Types, entities, predicates and theorems have distinct names. Reserve Bool, Nat, number, true, false, not, leb, ltb, eqb, beq, refl, grind, forall, exists, witness and the prefixes arg_ and answer_. Only a type may declare Money."
    meaning typed binding "Fields, parameters and quantified variables must be distinct in their own scope and cannot be true, false, forall, exists or witness."
    meaning typed entity "A nonempty nominal record of known types. Supply every field once in any order. Projection selects a declared field. Flatten nested records in declaration order."
    meaning typed predicate "A Boolean function of one or more arguments. Calls use previously declared predicates with matching arity and types."
    meaning typed expression "Projection binds before Boolean !, then comparisons, then & (and), | (or) and -> (implication). Implication associates right. Other binary operators fold left."
    meaning typed comparison "Order compatible numbers. Equality and inequality also compare Booleans. Every operator returns Bool."
    meaning typed theorem "Prove that the Boolean body equals true in AnTT. Bind universals by lambda and supply dependent pairs for existentials. Proof search uses grind and can fail."
    meaning typed forall "The property must hold for every value of the declared type."
    meaning typed exists "At least one value of the declared type must satisfy the property."
    meaning typed witness "One expression per existential, in declaration order. Each must have the bound type and may use only earlier variables."
    meaning typed given "Supply one closed argument list for the question. Accept supported or opposed only. The scenario proof checks the Boolean result by reduction."

    meaning evidence input "Declare each signed input once. ! requires explicit negative evidence. Missing reports establish neither sign."
    meaning evidence source "The first | starts a nonblank reason through the end of that line. Later bars, quotes, braces and # are ordinary text."
    meaning evidence fact "A confirmed report supplies evidence for a signed claim. Case facts must match declared inputs. Clause IDs are unique in the combined policy and case."
    meaning evidence rule "Start with no signs. Add the conclusion of every active clause whose premises all hold. Iterate to a fixed point. Unsupported cycles derive nothing."
    meaning evidence suggest "Inactive until explicitly assumed for one run. An assumption must name a suggestion. Combinations have no case assertion."
    meaning evidence outcomes "Positive only means supported, negative only means opposed, neither means unknown and both mean conflict."
    meaning evidence certificate "Prove each derived sign in all models of the active clauses. For each absent sign supply one model with that sign empty."
    meaning evidence contract "Require inputs, questions and acyclic rules only. Each premise and at least one sign of each question must be defined. Input signs cannot also be rule heads."

    predicate valid_reference(lexical: Bool, target_token: Bool, character: Bool) {
        (lexical -> target_token | character) & (character -> lexical)
    }

    predicate valid_piece(lookahead: Bool, modified: Bool, repeated: Bool, nullable: Bool) {
        !(lookahead & modified) & !(repeated & nullable)
    }

    predicate valid_model(typed: Bool, evidence: Bool, questions: Nat, cases: Nat) {
        (!typed | (!evidence & questions <= 1)) & (cases == 0 | questions > 0)
    }

    predicate valid_case(typed: Bool, given: Bool, evidence: Bool, partial: Bool, has_default: Bool) {
        has_default & (typed == given) & (!typed | (!evidence & !partial))
    }

    predicate applies(exploring: Bool, selections: Nat, matches: Bool) {
        !exploring & selections <= 1 & matches
    }

    predicate review_ready(independent: Bool, decisions: Nat, gaps: Nat, outstanding: Nat) {
        independent & decisions > 0 & gaps == 0 & outstanding == 0
    }

    predicate assignable(same: Bool, numeric_target: Bool, literal: Bool) {
        same | (numeric_target & literal)
    }

    predicate valid_operands(logical: Bool, equality: Bool, booleans: Bool, compatible_numbers: Bool) {
        (booleans & (logical | equality)) | (compatible_numbers & !logical)
    }

    predicate in_scope(binding_index: Nat, witness_index: Nat) {
        binding_index < witness_index
    }

    predicate active(suggested: Bool, assumed: Bool) {
        !suggested | assumed
    }

    predicate derive(known: Bool, all_premises: Bool) {
        !known & all_premises
    }

    predicate supported(positive: Bool, negative: Bool) { positive & !negative }
    predicate opposed(positive: Bool, negative: Bool) { !positive & negative }
    predicate unknown(positive: Bool, negative: Bool) { !positive & !negative }
    predicate conflict(positive: Bool, negative: Bool) { positive & negative }

    theorem tokens_cannot_call_syntax {
        !valid_reference(true, false, false)
    }

    theorem repetition_requires_progress {
        forall lookahead: Bool, forall nullable: Bool,
            valid_piece(lookahead, true, true, nullable) -> !lookahead & !nullable
    }

    theorem no_mixed_model {
        forall questions: Nat, forall cases: Nat,
            !valid_model(true, true, questions, cases)
    }

    theorem typed_cases_are_decisive {
        forall given: Bool, forall evidence: Bool, forall partial: Bool,
            valid_case(true, given, evidence, partial, true) -> given & !evidence & !partial
    }

    theorem combined_assumptions_skip_single_expectations {
        forall count: Nat, forall matches: Bool,
            count > 1 -> !applies(false, count, matches)
    }

    theorem readiness_requires_all_proofs {
        forall independent: Bool, forall decisions: Nat, forall gaps: Nat, forall outstanding: Nat,
            review_ready(independent, decisions, gaps, outstanding) -> outstanding == 0 & gaps == 0
    }

    theorem nominal_types_are_distinct {
        forall numeric_target: Bool, !assignable(false, numeric_target, false)
    }

    theorem no_boolean_ordering {
        !valid_operands(false, false, true, false)
    }

    theorem no_forward_witness {
        forall bound: Nat, forall position: Nat,
            bound >= position -> !in_scope(bound, position)
    }

    theorem suggestions_need_consent {
        forall assumed: Bool, active(true, assumed) == assumed
    }

    theorem no_spontaneous_derivation {
        forall known: Bool, !derive(known, false)
    }

    theorem outcomes_partition_evidence {
        forall positive: Bool, forall negative: Bool,
            (supported(positive, negative) != opposed(positive, negative)) !=
            (unknown(positive, negative) != conflict(positive, negative)) &
            !(supported(positive, negative) & opposed(positive, negative)) &
            !(unknown(positive, negative) & conflict(positive, negative))
    }

    theorem every_positive_has_a_conflict_witness {
        forall positive: Bool, exists negative: Bool,
            positive -> conflict(positive, negative)
        witness true
    }

    ask active description "May the evaluator use this clause?"

    case confirmed {
        given false, false
        expect supported
    }
    case pending {
        given true, false
        expect opposed
    }
    case assumed {
        given true, true
        expect supported
    }
}

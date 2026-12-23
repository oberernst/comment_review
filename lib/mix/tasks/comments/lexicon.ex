defmodule Mix.Tasks.Comments.Lexicon do
  @moduledoc """
  The phrases each lexical check reports.

  A pattern reads the prose of a unit, which has no inline code and no
  quotations.

  An `:except` pattern reads the code the unit describes, and a match there lets
  the unit pass.

  A unit is reported once per check, under the first pattern that
  matches.
  """

  alias Mix.Tasks.Comments.Unit

  @lexicons [
    register: [
      {~r/\bwould\b/i, "counterfactual"},
      {~r/\brather than\b/i, "negated definition"},
      {~r/,\s+not\b/i, "negated definition"},
      {~r/\binstead of\b/i, "negated definition"},
      {~r/\bnot an?\b/i, "negated definition"},
      {~r/\bcannot\b/i, "negated definition"},
      {~r/\bnever\b/i, "negated definition"},
      {~r/\bunlike\b/i, "comparison to a sibling"},
      {~r/\b(no longer|used to)\b/i, "prior implementation"},
      {~r/\b(don't|do not|must not|resist)\b/i, "prohibition"},
      {~r/\b(like an?|as if|think of)\b/i, "analogy"}
    ],
    justification: [
      {~r/\b(deliberately|by design|on purpose|the whole point|the point of|the reason|genuinely|actually|for simplicity|the trick)\b/i,
       "design defence"}
    ],
    # A hyphenated compound naming a property (`read-your-writes`) addresses
    # nobody.
    addressee: [{~r/(?<![-\w])(you|your|yours)(?![-\w])/i, "the second person"}],
    first_person: [
      {~r/(?<![-\w])([Ww]e|[Ww]e're|[Ww]e'll|[Ww]e've|[Oo]ur|[Oo]urs|us|[Ll]et's|my|I'm|I've|I'll)(?![-\w])/,
       "the first person"},
      {~r/\bI (?=[a-z]+\b)(?!of\b|and\b|or\b|is\b)/, "the first person"}
    ],
    marker: [
      {~r/\b(TODO|FIXME|XXX|HACK|KLUDGE|OPTIMIZE|TBD|TBC|WIP|NOCOMMIT)\b/, "a work marker"}
    ],
    placeholder: [
      {~r/\.\.\.\s*(existing|rest of)\b/i, "elided code"},
      {~r/\b(existing code (?:here|remains|unchanged|continues)|rest of the (?:code|file|function|module|implementation) (?:remains|stays|is unchanged|unchanged|goes))\b/i,
       "elided code"},
      {~r/\b(your|actual|real) (code|logic|implementation) (goes )?here\b/i, "elided code"},
      {~r/\bin a real(-world)? (app|application|system|implementation|project|scenario)\b/i,
       "a stand-in implementation"},
      {~r/\b(for (demonstration|demo|illustration|illustrative) purposes|simplified (version|implementation))\b/i,
       "a stand-in implementation"}
    ],
    provenance: [
      {~r/(\bAB#\d+|\b(PR|MR|issue|ticket|bug)\s*#?\d+|\b(see|fix|fixes|closes|from|per|in) #\d+)/i,
       "a tracker reference"},
      {~r/\b(as of|updated|added|changed|approved|approval|measured|verified|written|checked)\b[^.]{0,60}\b20\d\d-\d\d-\d\d\b/i,
       "a dated event"},
      {~r/(@author\b|\bauthor:)/i, "an author"},
      {~r/\b(this (PR|commit|patch|refactor|ticket)|as requested|per the (plan|review|ticket|request))\b/i,
       "the task at hand"},
      {~r/\b(phase|wave|milestone|sprint) \d/i, "the task at hand"}
    ],
    temporal: [
      {~r/\b(currently|at the moment|for now|for the time being|at present|nowadays)\b/i,
       "a passing present"},
      {~r/\b(previously|formerly|originally|historically|in the past)\b/i, "the past"},
      {~r/(?<!most )(?<!most-)\brecently\b/i, "the past"},
      {~r/\b(in the future|in a future (release|version)|(once|when|until) [^.]{2,40} (lands|ships|merges))\b/i,
       "the future"}
    ],
    caller: [
      {~r/\b((used|called|invoked|consumed) (only )?(by|from))\b/i, "a caller"}
    ],
    narration: [
      {~r/^(step \d+\b|(first|next|then|now|finally|lastly),)/i, "a narrated step"}
    ],
    signpost: [
      {~r/\b(note that|please note|note:|it(?:'s| is) (?:worth|important|useful|crucial|essential)|worth (?:noting|mentioning)|importantly|notably|keep in mind|bear in mind|in (?:summary|conclusion|essence|short|other words)|to summarize|overall,|at its core|simply put|to be clear|that said|needless to say|as mentioned|remember that)/i,
       "a signpost"}
    ],
    personification: [
      {~r/\b(answers|answering|refuses|refusing|hands|stays|staying|knows|sees|wants|thinks|believes|remembers|trusts|cares|buys|earns|rides|speaks|asks|tells|says|decides)\b/i,
       "code cast as a person"},
      {~r/(?<!connection )\brefused\b/i, "code cast as a person"},
      # The code can name either verb, as a floor holder or a carried value does.
      {~r/\b(carries|carrying)\b/i, "code cast as a person",
       except: ~r/(?<![A-Za-z])(?i:carr(y|ies|ied|ying))|(?<=[a-z])Carr(y|ies|ied|ying)/},
      {~r/\b(holds|holding)\b/i, "code cast as a person",
       except: ~r/(?<![A-Za-z])(?i:hold|held)|(?<=[a-z])(Hold|Held)/}
    ],
    vocabulary: [
      {~r/\b(additionally|furthermore|moreover|delv(?:e|es|ing)|robust(?:ly|ness)?|seamless(?:ly)?|comprehensive(?:ly)?|crucial(?:ly)?|pivotal|intrica(?:te|cies|cy)|meticulous(?:ly)?|tapestry|testament|showcas(?:e|es|ing)|foster(?:s|ing)?|garner(?:s|ed)?|bolster(?:s|ed)?|vibrant|holistic(?:ally)?|nuanced?|multifaceted|paradigm|synergy|interplay|leverag(?:e|es|ed|ing)|streamlin(?:e|es|ed|ing)|empower(?:s|ing)?|facilitat(?:e|es|ing)|underscor(?:es|ing) (?:the|its|how|that)|align(?:s|ed)? with|resonat\w+)\b/i,
       "machine vocabulary"},
      {~r/\b(powerful|elegant(?:ly)?|blazing(?:ly)?|cutting-edge|state-of-the-art|battle-tested|production-ready|production-grade|enterprise-grade|world-class|best-in-class|game-chang\w+|groundbreaking|revolutionary|effortless(?:ly)?|beautiful(?:ly)?|clever(?:ly)?|sophisticated|rock-solid|bulletproof|lightning-fast)\b/i,
       "promotion"}
    ],
    copula: [
      {~r/\b((serves?|stands?|acts?) as|(functions|operates) as an?|boasts?|is a testament)\b/i,
       "a dressed-up \"is\""}
    ],
    participle: [
      {~r/,\s+(thus |thereby |hence )?(ensuring|allowing|enabling|making|highlighting|reflecting|providing|preventing|guaranteeing|emphasizing|underscoring|contributing|fostering|facilitating|enhancing|improving)\b/i,
       "a trailing participle"}
    ],
    parallelism: [
      {~r/\bnot (only|just|merely|simply)\b/i, "a negative parallelism"},
      {~r/\b(isn't|is not|aren't|are not)\b[^.]{2,50}(, it's|, it is|\. It's|— it's)/i,
       "a negative parallelism"},
      {~r/\bno \w+, no \w+/i, "a negative parallelism"}
    ],
    idiom: [
      {~r/\b(under the hood|out of the box|belt[- ]and[- ](suspenders|braces)|foot-?guns?|load-bearing|on the fly|heavy lifting|silver bullet|rabbit hole|blast radius|behind the scenes|for free|in the wild|sanity[- ]check\w*|smoking gun|low-hanging|rule of thumb|the hard way|moving parts|kicks? in|boils? down|plays? nicely|last line of defen[cs]e|safety net|single source of truth|happy path|chicken[- ]and[- ]egg|gotchas?|seams?)\b/i,
       "an idiom"}
    ],
    filler: [
      {~r/\b(in order to|due to the fact|at this point in time|the fact that|(is|are) able to|ha(s|ve) the ability to|a (wide )?(variety|range) of|for the purposes? of|in the event (that|of)|utili[sz](e|es|ed|ing)|prior to|whether or not)\b/i,
       "padding"}
    ],
    intensifier: [
      {~r/\b(simply|easily|obviously|clearly|of course|trivially|basically|essentially|fundamentally|really|very|quite|extremely|incredibly|truly)\b/i,
       "an intensifier"}
    ],
    vague: [
      {~r/\b(etc|and so (on|forth)|and more|among others|somehow|(for|to) some reason|stuff|as appropriate)\b/i,
       "an open-ended list or cause"},
      {~r/\b(probably|perhaps|maybe|hopefully|presumably|arguably|somewhat|apparently|should work|sort of a?)\b/i,
       "a hedge"}
    ],
    emphasis: [
      {~r/\b(IMPORTANT|WARNING|CRITICAL|CAREFUL|BEWARE|NOTE)\b:?/, "shouting"},
      {~r/(?<![A-Z] )\b(NOT|ALWAYS|NEVER|ONLY)\b(?! [A-Z]{2})/, "shouting"},
      {~r/[a-z)]!(\s|$)/, "an exclamation"}
    ],
    question: [{~r{[a-z)]\?(\s+[A-Z`]|\s*$)}, "a question"}],
    symbol: [
      {~r/[\x{1F300}-\x{1FAFF}\x{2600}-\x{27BF}\x{2B50}]/u, "a pictograph"},
      {~r/[→⇒←⇐↔⟶]/u, "an arrow in place of a verb"},
      {~r/[“”‘’…]/u, "typographic punctuation"}
    ],
    repeated_word: [
      {~r/(?<![-\w])(?!(?:that|had|one)\b)([a-z]{2,}) \1(?![-\w])/, "a repeated word"}
    ],
    # Entries that are inline code alone enumerate values, and the lookahead
    # passes over them.
    colon_list: [
      {~r/(?:^|[.!?]\s)[^.:!?]{3,90}:\s(?!(?:`_`(?:,? (?:and|or) |, )?)+(?:[.(]|$))[^.,:]+,[^.,:]+(?:,| and | or )[^.]+/,
       "a label, a colon and a list"}
    ],
    language: [
      {~r/[^\p{Latin}\p{Greek}\p{Common}\p{Inherited}]{2,}/u, "prose outside English"}
    ]
  ]

  @doc "Each check `unit` fails, with the message naming the matched text."
  @spec matches(Unit.t()) :: [{atom(), String.t()}]
  def matches(unit) do
    Enum.flat_map(@lexicons, fn {check, patterns} -> match(check, patterns, unit) end)
  end

  defp match(check, patterns, unit) do
    Enum.find_value(patterns, [], fn pattern -> found(check, pattern, unit) end)
  end

  defp found(check, {pattern, kind, except: allowed}, unit) do
    if unit.code =~ allowed, do: nil, else: found(check, {pattern, kind}, unit)
  end

  defp found(check, {pattern, kind}, unit) do
    case Regex.run(pattern, unit.prose) do
      nil -> nil
      [found | _groups] -> [{check, message(kind, found)}]
    end
  end

  defp message(kind, found) do
    excerpt =
      found
      |> String.trim()
      |> String.slice(0, 40)

    "#{kind}: #{excerpt}"
  end
end

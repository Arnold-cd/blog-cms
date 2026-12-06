#[derive(Clone, Debug)]
pub struct GlyphEntry {
    pub code_point: &'static str,
    pub glyph: &'static str,
    pub name: &'static str,
    pub meaning: &'static str,
    pub ipa: &'static str,
    pub latin: &'static str,
    pub pukok_key: &'static str,
    pub pukok_word: &'static str,
}

#[derive(Clone, Debug)]
pub struct CheishingEntry {
    pub level: usize,
    pub meetei_word: &'static str,
    pub digits: &'static str,
    pub roman_name: &'static str,
    pub value: &'static str,
    pub meaning: &'static str,
}

#[derive(Clone, Debug)]
pub struct KhutamEntry {
    pub name: &'static str,
    pub symbol: &'static str,
    pub pukok_key: &'static str,
    pub pukok_word: &'static str,
    pub description: &'static str,
}

#[derive(Clone, Debug)]
pub struct VowelEntry {
    pub glyph: &'static str,
    pub name: &'static str,
    pub ipa: &'static str,
    pub latin: &'static str,
    pub description: &'static str,
    pub components: &'static str,
    pub example: &'static str,
    pub example_meaning: &'static str,
}

pub fn core_18() -> Vec<GlyphEntry> {
    vec![
        GlyphEntry { code_point: "U+ABC0", glyph: "ꯀ", name: "Kok", meaning: "Head / Brain", ipa: "[kɔk]", latin: "k", pukok_key: "k", pukok_word: "k[oK" },
        GlyphEntry { code_point: "U+ABC1", glyph: "ꯁ", name: "Sam", meaning: "Nerves / Hair", ipa: "[səm]", latin: "s", pukok_key: "s", pukok_word: "s[M" },
        GlyphEntry { code_point: "U+ABC2", glyph: "ꯂ", name: "Lai", meaning: "Forehead", ipa: "[lai]", latin: "l", pukok_key: "l", pukok_word: "lJE" },
        GlyphEntry { code_point: "U+ABC3", glyph: "ꯃ", name: "Meet", meaning: "Eye", ipa: "[mit]", latin: "m", pukok_key: "m", pukok_word: "im[T" },
        GlyphEntry { code_point: "U+ABC4", glyph: "ꯄ", name: "Pa", meaning: "Eyebrow / Eyelash", ipa: "[pa]", latin: "p", pukok_key: "p", pukok_word: "pJ" },
        GlyphEntry { code_point: "U+ABC5", glyph: "ꯅ", name: "Na", meaning: "Ear", ipa: "[na]", latin: "n", pukok_key: "n", pukok_word: "nJ" },
        GlyphEntry { code_point: "U+ABC6", glyph: "ꯆ", name: "Cheel", meaning: "Lips", ipa: "[tʃil]", latin: "ch", pukok_key: "c", pukok_word: "ciL" },
        GlyphEntry { code_point: "U+ABC7", glyph: "ꯇ", name: "Til", meaning: "Saliva", ipa: "[til]", latin: "t", pukok_key: "t", pukok_word: "itL" },
        GlyphEntry { code_point: "U+ABC8", glyph: "ꯈ", name: "Khou", meaning: "Throat", ipa: "[kʰəw]", latin: "kh", pukok_key: "x", pukok_word: "xO" },
        GlyphEntry { code_point: "U+ABC9", glyph: "ꯉ", name: "Ngou", meaning: "Uvula / Neck", ipa: "[ŋəw]", latin: "ng", pukok_key: "q", pukok_word: "qO" },
        GlyphEntry { code_point: "U+ABCA", glyph: "ꯊ", name: "Thou", meaning: "Chest", ipa: "[tʰəw]", latin: "th", pukok_key: "z", pukok_word: "zO" },
        GlyphEntry { code_point: "U+ABCB", glyph: "ꯋ", name: "Waii", meaning: "Navel", ipa: "[wai]", latin: "w", pukok_key: "w", pukok_word: "w[JE" },
        GlyphEntry { code_point: "U+ABCC", glyph: "ꯌ", name: "Yang", meaning: "Spine / Vertebrae", ipa: "[jaŋ]", latin: "y", pukok_key: "y", pukok_word: "y[JQ" },
        GlyphEntry { code_point: "U+ABCD", glyph: "ꯍ", name: "Hook", meaning: "Joints", ipa: "[huk]", latin: "h", pukok_key: "h", pukok_word: "h[FK" },
        GlyphEntry { code_point: "U+ABCE", glyph: "ꯎ", name: "Oon", meaning: "Skin", ipa: "[un]", latin: "u", pukok_key: "u", pukok_word: "u[N" },
        GlyphEntry { code_point: "U+ABCF", glyph: "ꯏ", name: "Ee", meaning: "Blood", ipa: "[i]", latin: "e", pukok_key: "e", pukok_word: "e" },
        GlyphEntry { code_point: "U+ABD0", glyph: "ꯐ", name: "Pham", meaning: "Phambee / Sperm", ipa: "[pʰəm]", latin: "ph / f", pukok_key: "f", pukok_word: "f[M" },
        GlyphEntry { code_point: "U+ABD1", glyph: "ꯑ", name: "Ating_aa", meaning: "Sky / Eternity", ipa: "[atiŋ-aː]", latin: "a", pukok_key: "a", pukok_word: "atIHaJ" },
    ]
}

pub fn lom_9() -> Vec<GlyphEntry> {
    vec![
        GlyphEntry { code_point: "U+ABD2", glyph: "ꯒ", name: "Ga", meaning: "kok lom", ipa: "[gɔk]", latin: "g", pukok_key: "g", pukok_word: "k loM" },
        GlyphEntry { code_point: "U+ABD3", glyph: "ꯓ", name: "Jha", meaning: "sam lom", ipa: "[dʒʱəm]", latin: "jh", pukok_key: "S", pukok_word: "s loM" },
        GlyphEntry { code_point: "U+ABD4", glyph: "ꯔ", name: "Ra", meaning: "lai lom", ipa: "[rai]", latin: "r", pukok_key: "r", pukok_word: "l loM" },
        GlyphEntry { code_point: "U+ABD5", glyph: "ꯕ", name: "Ba", meaning: "Paa lom", ipa: "[ba]", latin: "b", pukok_key: "b", pukok_word: "p loM" },
        GlyphEntry { code_point: "U+ABD6", glyph: "ꯖ", name: "Ja", meaning: "chin lom", ipa: "[dʒil]", latin: "j", pukok_key: "j", pukok_word: "c loM" },
        GlyphEntry { code_point: "U+ABD7", glyph: "ꯗ", name: "Da", meaning: "Tin lom", ipa: "[dil]", latin: "d", pukok_key: "d", pukok_word: "t loM" },
        GlyphEntry { code_point: "U+ABD8", glyph: "ꯘ", name: "Gha", meaning: "khou lom", ipa: "[gʱəw]", latin: "gh", pukok_key: "G", pukok_word: "x loM" },
        GlyphEntry { code_point: "U+ABD9", glyph: "ꯙ", name: "Dha", meaning: "thou lom", ipa: "[dʱəw]", latin: "dh", pukok_key: "D", pukok_word: "z loM" },
        GlyphEntry { code_point: "U+ABDA", glyph: "ꯚ", name: "Bha", meaning: "Pham lom", ipa: "[bʱəm]", latin: "bh / v", pukok_key: "v", pukok_word: "f loM" },
    ]
}

pub fn lolsum_10() -> Vec<GlyphEntry> {
    vec![
        GlyphEntry { code_point: "U+ABDB", glyph: "ꯛ", name: "kok-lolsum", meaning: "Final -k", ipa: "[-k]", latin: "-k", pukok_key: "K", pukok_word: "k loLsuM" },
        GlyphEntry { code_point: "U+ABDC", glyph: "ꯜ", name: "lai-lolsum", meaning: "Final -l", ipa: "[-l]", latin: "-l", pukok_key: "L", pukok_word: "l loLsuM" },
        GlyphEntry { code_point: "U+ABDD", glyph: "ꯝ", name: "meet-lolsum", meaning: "Final -m", ipa: "[-m]", latin: "-m", pukok_key: "M", pukok_word: "m loLsuM" },
        GlyphEntry { code_point: "U+ABDE", glyph: "ꯞ", name: "paa-lolsum", meaning: "Final -p", ipa: "[-p]", latin: "-p", pukok_key: "P", pukok_word: "p loLsuM" },
        GlyphEntry { code_point: "U+ABDF", glyph: "ꯟ", name: "Naa-lolsum", meaning: "Final -n", ipa: "[-n]", latin: "-n", pukok_key: "N", pukok_word: "n loLsuM" },
        GlyphEntry { code_point: "U+ABE0", glyph: "ꯠ", name: "til-lolsum", meaning: "Final -t", ipa: "[-t]", latin: "-t", pukok_key: "T", pukok_word: "t loLsuM" },
        GlyphEntry { code_point: "U+ABE1", glyph: "ꯡ", name: "Ngou-lolsum", meaning: "Final -ng", ipa: "[-ŋ]", latin: "-ng", pukok_key: "Q", pukok_word: "q loLsuM" },
        GlyphEntry { code_point: "U+ABCE", glyph: "ꯎ", name: "Oon-lolsum", meaning: "Final -u", ipa: "[-u]", latin: "-u", pukok_key: "U", pukok_word: "u loLsuM" },
        GlyphEntry { code_point: "U+ABE2", glyph: "ꯢ", name: "Ee-lolsum", meaning: "Final -i", ipa: "[-i]", latin: "-i", pukok_key: "E", pukok_word: "e loLsuM" },
        GlyphEntry { code_point: "U+ABD1", glyph: "ꯑ", name: "Atingaa-lolsum", meaning: "Final -a", ipa: "[-a]", latin: "-a", pukok_key: "A", pukok_word: "a loLsuM" },
    ]
}

pub fn cheitap_9() -> Vec<GlyphEntry> {
    vec![
        GlyphEntry { code_point: "U+ABE5", glyph: "ꯥ", name: "Aa-tap", meaning: "Downward vowel -aa (ꯀꯥ = ka)", ipa: "/a/", latin: "aa", pukok_key: "J", pukok_word: "atJP" },
        GlyphEntry { code_point: "U+ABE4", glyph: "ꯤ", name: "Eenap", meaning: "Overhead vowel -ee (ꯀꯤ = kee)", ipa: "/iː/", latin: "ee", pukok_key: "I", pukok_word: "eenJP" },
        GlyphEntry { code_point: "U+AAEB", glyph: "ꫫ", name: "inap", meaning: "Vowel diacritic -i (ꯀꫫ = ki)", ipa: "/i/", latin: "i", pukok_key: "i", pukok_word: "inJP" },
        GlyphEntry { code_point: "U+ABE6", glyph: "ꯦ", name: "Yat-nap", meaning: "Vowel diacritic -ye / -yat (ꯀꯦ)", ipa: "/e/", latin: "ye", pukok_key: "Y", pukok_word: "yYTnJP" },
        GlyphEntry { code_point: "U+ABE9", glyph: "ꯩ", name: "Chei-nap", meaning: "Vowel diacritic -ei (ꯀꯩ = kei)", ipa: "/ei/", latin: "ei", pukok_key: "C", pukok_word: "cCnJP" },
        GlyphEntry { code_point: "U+ABE7", glyph: "ꯧ", name: "Shou-nap", meaning: "Vowel diacritic -ou (ꯀꯧ = kou)", ipa: "/ou/", latin: "ou", pukok_key: "O", pukok_word: "sOnJP" },
        GlyphEntry { code_point: "U+ABE3", glyph: "ꯣ", name: "Ot-nap", meaning: "Vowel diacritic -o (ꯀꯣ = ko)", ipa: "/o/", latin: "o", pukok_key: "o", pukok_word: "aoTnJP" },
        GlyphEntry { code_point: "U+ABE8", glyph: "ꯨ", name: "Uu-nap", meaning: "Under-curl vowel -u (ꯀꯨ = ku)", ipa: "/u/", latin: "u", pukok_key: "F", pukok_word: "uFnJP" },
        GlyphEntry { code_point: "U+ABEA", glyph: "ꯪ", name: "Nung", meaning: "Overhead nasal sign (ꯀꯪ = kang)", ipa: "/ŋ/", latin: "ng", pukok_key: "H", pukok_word: "nFH" },
    ]
}

pub fn special_marks_3() -> Vec<GlyphEntry> {
    vec![
        GlyphEntry { code_point: "U+ABEB", glyph: "꯫", name: "Cheikhei", meaning: "Sentence terminal / Full stop", ipa: "", latin: "||", pukok_key: ";", pukok_word: "" },
        GlyphEntry { code_point: "U+ABEC", glyph: "꯬", name: "Lum Iyek", meaning: "Heavy falling tone marker", ipa: "", latin: "", pukok_key: "", pukok_word: "" },
        GlyphEntry { code_point: "U+ABED", glyph: "꯭", name: "Apun Iyek", meaning: "Virama / Conjunct underline", ipa: "", latin: "", pukok_key: "", pukok_word: "" },
    ]
}

pub fn numerals_11() -> Vec<GlyphEntry> {
    vec![
        GlyphEntry { code_point: "U+ABF1", glyph: "꯱", name: "ama (1)", meaning: "One / Ama", ipa: "[əma]", latin: "1", pukok_key: "#", pukok_word: "amJ=#" },
        GlyphEntry { code_point: "U+ABF2", glyph: "꯲", name: "ani (2)", meaning: "Two / Ani", ipa: "[əni]", latin: "2", pukok_key: "2", pukok_word: "ain=2" },
        GlyphEntry { code_point: "U+ABF3", glyph: "꯳", name: "ahum (3)", meaning: "Three / Ahum", ipa: "[əhum]", latin: "3", pukok_key: "3", pukok_word: "ahFM=3" },
        GlyphEntry { code_point: "U+ABF4", glyph: "꯴", name: "mali (4)", meaning: "Four / Mali", ipa: "[məli]", latin: "4", pukok_key: "4", pukok_word: "mil[=4" },
        GlyphEntry { code_point: "U+ABF5", glyph: "꯵", name: "manga (5)", meaning: "Five / Manga", ipa: "[maŋa]", latin: "5", pukok_key: "5", pukok_word: "mqJ=5" },
        GlyphEntry { code_point: "U+ABF6", glyph: "꯶", name: "taluk (6)", meaning: "Six / Taluk", ipa: "[taluk]", latin: "6", pukok_key: "6", pukok_word: "tlFK=6" },
        GlyphEntry { code_point: "U+ABF7", glyph: "꯷", name: "talet (7)", meaning: "Seven / Talet", ipa: "[təlet]", latin: "7", pukok_key: "7", pukok_word: "tl[YT=7" },
        GlyphEntry { code_point: "U+ABF8", glyph: "꯸", name: "nepal (8)", meaning: "Eight / Nepal", ipa: "[nepal]", latin: "8", pukok_key: "8", pukok_word: "inpJL=8" },
        GlyphEntry { code_point: "U+ABF9", glyph: "꯹", name: "mapan (9)", meaning: "Nine / Mapan", ipa: "[mapan]", latin: "9", pukok_key: "9", pukok_word: "mJpJN=9" },
        GlyphEntry { code_point: "U+ABF1+ABF0", glyph: "꯱꯰", name: "tala (10)", meaning: "Ten / Tala", ipa: "[təla]", latin: "10", pukok_key: "10", pukok_word: "tJl[J=10" },
        GlyphEntry { code_point: "U+ABF0", glyph: "꯰", name: "phun (0)", meaning: "Zero / Phun", ipa: "[pʰun]", latin: "0", pukok_key: "0", pukok_word: "fFN=0" },
    ]
}

pub fn cheishing_thiba() -> Vec<CheishingEntry> {
    vec![
        CheishingEntry { level: 1, meetei_word: "ꯑꯃ", digits: "꯱", roman_name: "Ama", value: "1", meaning: "One (Units)" },
        CheishingEntry { level: 2, meetei_word: "ꯇꯂꯥ", digits: "꯱꯰", roman_name: "Tala", value: "10", meaning: "Ten (Canonical Tala)" },
        CheishingEntry { level: 3, meetei_word: "ꯆꯥ", digits: "꯱꯰꯰", roman_name: "Cha", value: "100", meaning: "Hundred" },
        CheishingEntry { level: 4, meetei_word: "ꯂꯤꯁꯤꯡ", digits: "꯱꯰꯰꯰", roman_name: "Lishing", value: "1,000", meaning: "Thousand" },
        CheishingEntry { level: 5, meetei_word: "ꯂꯤꯁꯤꯡ ꯇꯂꯥ", digits: "꯱꯰꯰꯰꯰", roman_name: "Lishing Tala", value: "10,000", meaning: "Ten Thousand" },
        CheishingEntry { level: 6, meetei_word: "ꯂꯤꯆꯥ", digits: "꯱꯰꯰꯰꯰꯰", roman_name: "Licha", value: "100,000", meaning: "One Lakh (Hundred Thousand)" },
        CheishingEntry { level: 7, meetei_word: "ꯂꯤꯆꯥ ꯇꯂꯥ", digits: "꯱꯰꯰꯰꯰꯰꯰", roman_name: "Licha Tala", value: "1,000,000", meaning: "Ten Lakhs (One Million)" },
        CheishingEntry { level: 8, meetei_word: "ꯂꯤꯄꯨꯟ", digits: "꯱꯰꯰꯰꯰꯰꯰꯰", roman_name: "Lipun", value: "10,000,000", meaning: "One Crore (Ten Million)" },
        CheishingEntry { level: 9, meetei_word: "ꯂꯤꯄꯨꯟ ꯇꯂꯥ", digits: "꯱꯰꯰꯰꯰꯰꯰꯰꯰", roman_name: "Lipun Tala", value: "100,000,000", meaning: "Ten Crores (Hundred Million)" },
        CheishingEntry { level: 10, meetei_word: "ꯂꯤꯄꯣꯛ", digits: "꯱꯰꯰꯰꯰꯰꯰꯰꯰꯰", roman_name: "Lipok", value: "1,000,000,000", meaning: "One Billion" },
        CheishingEntry { level: 11, meetei_word: "ꯂꯤꯄꯣꯛ ꯇꯂꯥ", digits: "꯱꯰꯰꯰꯰꯰꯰꯰꯰꯰꯰", roman_name: "Lipok Tala", value: "10,000,000,000", meaning: "Ten Billions" },
        CheishingEntry { level: 12, meetei_word: "ꯂꯤꯀꯩ", digits: "꯱꯰꯰꯰꯰꯰꯰꯰꯰꯰꯰꯰", roman_name: "Likei", value: "100,000,000,000", meaning: "Hundred Billions" },
        CheishingEntry { level: 13, meetei_word: "ꯂꯤꯀꯩ ꯇꯂꯥ", digits: "꯱꯰꯰꯰꯰꯰꯰꯰꯰꯰꯰꯰꯰", roman_name: "Likei Tala", value: "1,000,000,000,000", meaning: "One Trillion" },
        CheishingEntry { level: 14, meetei_word: "ꯄꯨ ꯑꯃ", digits: "꯱꯰꯰꯰꯰꯰꯰꯰꯰꯰꯰꯰꯰꯰", roman_name: "Puu Ama", value: "10,000,000,000,000", meaning: "Ten Trillions" },
    ]
}

pub fn khutam_5() -> Vec<KhutamEntry> {
    vec![
        KhutamEntry { name: "khaitokpa", symbol: "-", pukok_key: "\\", pukok_word: "xEtYkpJ", description: "-(minus) Subtraction" },
        KhutamEntry { name: "tinshinpa", symbol: "+", pukok_key: "/", pukok_word: "tinsinpJ", description: "+(plus) Addition" },
        KhutamEntry { name: "punpa", symbol: "x / *", pukok_key: "-", pukok_word: "punpJ", description: "x(multiply) Multiplication" },
        KhutamEntry { name: "yenthokpa", symbol: "/", pukok_key: "|", pukok_word: "yentYkpJ", description: "/(division) Division" },
        KhutamEntry { name: "mannapa", symbol: "=", pukok_key: ":", pukok_word: "mJnnJpJ", description: "=(equal) Equal To" },
    ]
}

pub fn khutam_signs() -> Vec<KhutamEntry> {
    vec![
        KhutamEntry { name: "khakpa", symbol: "(", pukok_key: "|", pukok_word: "xJkpJ", description: "Sentence delimiter / Pause" },
        KhutamEntry { name: "cheikhan", symbol: "|", pukok_key: ",", pukok_word: "cexJn", description: "Comma / Single stroke" },
        KhutamEntry { name: "kheipa", symbol: "||", pukok_key: ".", pukok_word: "xEpJ", description: "Full stop / Double stroke" },
        KhutamEntry { name: "cheikhei", symbol: "||", pukok_key: ";", pukok_word: "cexE", description: "Sentence end / Double danda" },
        KhutamEntry { name: "lompa", symbol: ".", pukok_key: "]", pukok_word: "lYmpJ", description: "Lom inflection mark (dot)" },
        KhutamEntry { name: "lumpa", symbol: "..", pukok_key: "[", pukok_word: "lumpJ", description: "Double dot mark" },
        KhutamEntry { name: "punpa", symbol: "-", pukok_key: "*", pukok_word: "punpJ", description: "Hyphen / Joining mark" },
        KhutamEntry { name: "apun", symbol: "--", pukok_key: ":", pukok_word: "apun", description: "Apun conjunct underline" },
        KhutamEntry { name: "angakpa", symbol: "!", pukok_key: "!", pukok_word: "a.qJkpJ", description: "Exclamation mark" },
        KhutamEntry { name: "hangpa", symbol: "?", pukok_key: "?", pukok_word: "hQpJ", description: "Question mark" },
        KhutamEntry { name: "sampal", symbol: "( )", pukok_key: "()", pukok_word: "sMpl", description: "Parentheses / Brackets" },
        KhutamEntry { name: "leihoulon pulon 5", symbol: ".....", pukok_key: "V", pukok_word: "le.hHlYn pulYn 5", description: "Leihoulon pulon sign (5 dots)" },
        KhutamEntry { name: "eemulon 6", symbol: "......", pukok_key: "X", pukok_word: "e.mulYn 6", description: "Eemulon sign (6 dots)" },
    ]
}

pub fn independent_vowels_7() -> Vec<VowelEntry> {
    vec![
        VowelEntry { glyph: "ꯑ", name: "Atiya (Carrier)", ipa: "/ə/", latin: "a / ə", description: "Base vowel /ə/ and universal carrier for compound vowels.", components: "Letter Atiya (U+ABD1)", example: "ꯑꯃ (ama)", example_meaning: "one" },
        VowelEntry { glyph: "ꯏ", name: "I", ipa: "/i/", latin: "i", description: "Independent vowel I (used word-initially or in hiatus).", components: "Letter I (U+ABCF)", example: "ꯏꯃꯥ (ima)", example_meaning: "mother" },
        VowelEntry { glyph: "ꯎ", name: "U", ipa: "/u/", latin: "u", description: "Independent vowel U (used word-initially or in hiatus).", components: "Letter U (U+ABCE)", example: "ꯎꯆꯦꯛ (uchek)", example_meaning: "bird" },
        VowelEntry { glyph: "ꯑꯣ", name: "O", ipa: "/o/", latin: "o", description: "Independent vowel O formed with carrier Atiya + Ot-nap.", components: "ꯑ + ꯣ (U+ABE3)", example: "ꯑꯣꯏꯅ (oina)", example_meaning: "like, left" },
        VowelEntry { glyph: "ꯑꯦ", name: "E", ipa: "/e/", latin: "e", description: "Independent vowel E formed with carrier Atiya + Yat-nap.", components: "ꯑ + ꯦ (U+ABE6)", example: "ꯑꯦꯞꯔꯤꯜ (april)", example_meaning: "April" },
        VowelEntry { glyph: "ꯑꯧ", name: "OU / AU", ipa: "/ou/ or /ew/", latin: "ou / au", description: "Independent diphthong OU/AU with Atiya + Shou-nap.", components: "ꯑ + ꯧ (U+ABE7)", example: "ꯑꯧꯔꯥꯡꯕ (aurangba)", example_meaning: "bright" },
        VowelEntry { glyph: "ꯑꯩ", name: "AI / EI", ipa: "/ai/ or /ej/", latin: "ai / ei", description: "Independent diphthong AI/EI with Atiya + Chei-nap.", components: "ꯑ + ꯩ (U+ABE9)", example: "ꯑꯩꯈꯣꯏ (eikhoi)", example_meaning: "we / us" },
    ]
}

pub fn extensions_block() -> Vec<GlyphEntry> {
    vec![
        GlyphEntry { code_point: "U+AAE0", glyph: "ꫠ", name: "Letter E", meaning: "Independent vowel E", ipa: "", latin: "", pukok_key: "", pukok_word: "" },
        GlyphEntry { code_point: "U+AAE1", glyph: "ꫡ", name: "Letter O", meaning: "Independent vowel O", ipa: "", latin: "", pukok_key: "", pukok_word: "" },
        GlyphEntry { code_point: "U+AAE2", glyph: "ꫢ", name: "Letter Cha", meaning: "Extension consonant cha", ipa: "", latin: "", pukok_key: "", pukok_word: "" },
        GlyphEntry { code_point: "U+AAE3", glyph: "ꫣ", name: "Letter Nya", meaning: "Extension consonant nya", ipa: "", latin: "", pukok_key: "", pukok_word: "" },
        GlyphEntry { code_point: "U+AAE4", glyph: "ꫤ", name: "Letter Tta", meaning: "Retroflex consonant tta", ipa: "", latin: "", pukok_key: "", pukok_word: "" },
        GlyphEntry { code_point: "U+AAE5", glyph: "ꫥ", name: "Letter Ttha", meaning: "Retroflex consonant ttha", ipa: "", latin: "", pukok_key: "", pukok_word: "" },
        GlyphEntry { code_point: "U+AAE6", glyph: "ꫦ", name: "Letter Dda", meaning: "Retroflex consonant dda", ipa: "", latin: "", pukok_key: "", pukok_word: "" },
        GlyphEntry { code_point: "U+AAE7", glyph: "ꫧ", name: "Letter Ddha", meaning: "Retroflex consonant ddha", ipa: "", latin: "", pukok_key: "", pukok_word: "" },
        GlyphEntry { code_point: "U+AAE8", glyph: "ꫨ", name: "Letter Nna", meaning: "Retroflex consonant nna", ipa: "", latin: "", pukok_key: "", pukok_word: "" },
        GlyphEntry { code_point: "U+AAE9", glyph: "ꫩ", name: "Letter Sha", meaning: "Sibilant sha", ipa: "", latin: "", pukok_key: "", pukok_word: "" },
        GlyphEntry { code_point: "U+AAEA", glyph: "ꫪ", name: "Letter Ssa", meaning: "Retroflex ssa", ipa: "", latin: "", pukok_key: "", pukok_word: "" },
        GlyphEntry { code_point: "U+AAEB", glyph: "ꫫ", name: "Vowel Sign II", meaning: "Long vowel sign ii", ipa: "", latin: "", pukok_key: "", pukok_word: "" },
        GlyphEntry { code_point: "U+AAEC", glyph: "ꫬ", name: "Vowel Sign UU", meaning: "Long vowel sign uu", ipa: "", latin: "", pukok_key: "", pukok_word: "" },
        GlyphEntry { code_point: "U+AAED", glyph: "ꫭ", name: "Vowel Sign AAI", meaning: "Vowel sign aai", ipa: "", latin: "", pukok_key: "", pukok_word: "" },
        GlyphEntry { code_point: "U+AAEE", glyph: "ꫮ", name: "Vowel Sign AU", meaning: "Vowel sign au", ipa: "", latin: "", pukok_key: "", pukok_word: "" },
        GlyphEntry { code_point: "U+AAEF", glyph: "ꫯ", name: "Vowel Sign AAU", meaning: "Vowel sign aau", ipa: "", latin: "", pukok_key: "", pukok_word: "" },
        GlyphEntry { code_point: "U+AAF0", glyph: "꫰", name: "Cheikhan", meaning: "Single danda / Comma", ipa: "", latin: "", pukok_key: "", pukok_word: "" },
        GlyphEntry { code_point: "U+AAF1", glyph: "꫱", name: "Ahang Khudam", meaning: "Meetei Mayek Question Mark (?)", ipa: "", latin: "", pukok_key: "", pukok_word: "" },
        GlyphEntry { code_point: "U+AAF2", glyph: "ꫲ", name: "Anji", meaning: "Puya Sacred Invocatory sign", ipa: "", latin: "", pukok_key: "", pukok_word: "" },
        GlyphEntry { code_point: "U+AAF3", glyph: "ꫳ", name: "Syllable Repetition", meaning: "Repeats preceding syllable", ipa: "", latin: "", pukok_key: "", pukok_word: "" },
        GlyphEntry { code_point: "U+AAF4", glyph: "ꫴ", name: "Word Repetition", meaning: "Repeats preceding word", ipa: "", latin: "", pukok_key: "", pukok_word: "" },
        GlyphEntry { code_point: "U+AAF5", glyph: "ꫵ", name: "Visarga", meaning: "Meetei Mayek Visarga", ipa: "", latin: "", pukok_key: "", pukok_word: "" },
        GlyphEntry { code_point: "U+AAF6", glyph: "꫶", name: "Virama", meaning: "Extension Virama mark", ipa: "", latin: "", pukok_key: "", pukok_word: "" },
    ]
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
#[allow(dead_code)]
pub enum ScriptMode {
    Original,
    Meetei,
    Pukok,
}

impl ScriptMode {
    pub fn from_param(raw: &str) -> Self {
        match raw.trim().to_ascii_lowercase().as_str() {
            "meetei" | "mni" | "unicode" | "pukok" | "pukok-eeyek" => Self::Pukok,
            _ => Self::Original,
        }
    }

    pub fn as_str(self) -> &'static str {
        match self {
            Self::Original => "original",
            Self::Meetei => "meetei",
            Self::Pukok => "pukok",
        }
    }
}

/// Translates Markdown into Meetei Mayek Unicode or Pukok Eeyek calligraphy key sequences
/// while keeping URLs (`![alt](url)`, `[text](url)`), code blocks, and inline code intact.
pub fn translate_markdown(markdown: &str, mode: ScriptMode) -> String {
    if mode == ScriptMode::Original {
        return markdown.to_string();
    }

    let mut out = Vec::new();
    let mut in_code_block = false;

    for line in markdown.lines() {
        let trimmed = line.trim();
        if trimmed.starts_with("```") {
            in_code_block = !in_code_block;
            out.push(line.to_string());
            continue;
        }
        if in_code_block || trimmed.is_empty() || trimmed == "---" || trimmed == "***" {
            out.push(line.to_string());
            continue;
        }

        // Preserve leading heading hashes, blockquotes, or list markers
        if let Some((prefix, rest)) = split_markdown_prefix(line) {
            out.push(format!("{prefix}{}", translate_inline_markdown(rest, mode)));
        } else if trimmed.starts_with('|') && trimmed.ends_with('|') {
            if is_markdown_table_separator(trimmed) {
                out.push(line.to_string());
            } else {
                let parts: Vec<String> = line
                    .split('|')
                    .enumerate()
                    .map(|(i, cell)| {
                        if i == 0 || cell.is_empty() {
                            cell.to_string()
                        } else {
                            translate_inline_markdown(cell, mode)
                        }
                    })
                    .collect();
                out.push(parts.join("|"));
            }
        } else {
            out.push(translate_inline_markdown(line, mode));
        }
    }

    out.join("\n")
}

pub fn translate_plain(text: &str, mode: ScriptMode) -> String {
    match mode {
        ScriptMode::Original => text.to_string(),
        ScriptMode::Meetei => translate_to_meetei_unicode(text),
        ScriptMode::Pukok => convert_unicode_to_pukok(&translate_to_meetei_unicode(text)),
    }
}

fn split_markdown_prefix(line: &str) -> Option<(&str, &str)> {
    let bytes = line.as_bytes();
    if bytes.starts_with(b"#") {
        let mut i = 0;
        while i < bytes.len() && i < 6 && bytes[i] == b'#' {
            i += 1;
        }
        if i < bytes.len() && bytes[i] == b' ' {
            return Some((&line[..i + 1], &line[i + 1..]));
        }
    }
    let trimmed_start = line.trim_start();
    let indent = line.len() - trimmed_start.len();
    if let Some(after) = trimmed_start.strip_prefix("> ") {
        return Some((&line[..indent + 2], after));
    }
    for marker in ["- ", "* ", "+ "] {
        if let Some(after) = trimmed_start.strip_prefix(marker) {
            return Some((&line[..indent + 2], after));
        }
    }
    None
}

fn is_markdown_table_separator(trimmed: &str) -> bool {
    trimmed
        .chars()
        .all(|c| matches!(c, '|' | '-' | ':' | ' '))
}

fn translate_inline_markdown(line: &str, mode: ScriptMode) -> String {
    let mut out = String::with_capacity(line.len());
    let chars: Vec<char> = line.chars().collect();
    let n = chars.len();
    let mut i = 0;
    let mut plain_buf = String::new();

    while i < n {
        // Inline code: `...`
        if chars[i] == '`' {
            if !plain_buf.is_empty() {
                out.push_str(&translate_plain(&plain_buf, mode));
                plain_buf.clear();
            }
            let start = i;
            i += 1;
            while i < n && chars[i] != '`' {
                i += 1;
            }
            if i < n {
                i += 1;
            }
            out.extend(&chars[start..i]);
            continue;
        }

        // Image or Link: ![alt](url) or [label](url)
        let is_img = chars[i] == '!' && i + 1 < n && chars[i + 1] == '[';
        if is_img || chars[i] == '[' {
            if let Some((label, url, next_idx)) = parse_md_link(&chars, if is_img { i + 1 } else { i }) {
                if !plain_buf.is_empty() {
                    out.push_str(&translate_plain(&plain_buf, mode));
                    plain_buf.clear();
                }
                if is_img {
                    out.push('!');
                }
                out.push('[');
                out.push_str(&translate_plain(&label, mode));
                out.push_str("](");
                out.push_str(&url);
                out.push(')');
                i = next_idx;
                continue;
            }
        }

        // Raw HTML tag <...>
        if chars[i] == '<' {
            if let Some(close_offset) = chars[i..].iter().position(|&c| c == '>') {
                if !plain_buf.is_empty() {
                    out.push_str(&translate_plain(&plain_buf, mode));
                    plain_buf.clear();
                }
                out.extend(&chars[i..=i + close_offset]);
                i += close_offset + 1;
                continue;
            }
        }

        plain_buf.push(chars[i]);
        i += 1;
    }

    if !plain_buf.is_empty() {
        out.push_str(&translate_plain(&plain_buf, mode));
    }

    out
}

fn parse_md_link(chars: &[char], bracket_idx: usize) -> Option<(String, String, usize)> {
    let n = chars.len();
    if bracket_idx >= n || chars[bracket_idx] != '[' {
        return None;
    }
    let mut j = bracket_idx + 1;
    while j < n && chars[j] != ']' {
        if chars[j] == '\n' {
            return None;
        }
        j += 1;
    }
    if j + 1 >= n || chars[j + 1] != '(' {
        return None;
    }
    let label: String = chars[bracket_idx + 1..j].iter().collect();
    let mut k = j + 2;
    while k < n && chars[k] != ')' {
        if chars[k] == '\n' {
            return None;
        }
        k += 1;
    }
    if k >= n {
        return None;
    }
    let url: String = chars[j + 2..k].iter().collect();
    Some((label, url, k + 1))
}

/// Converts Latin/English/Bengali text into standard Unicode Meetei Mayek.
pub fn translate_to_meetei_unicode(input: &str) -> String {
    if input.trim().is_empty() {
        return String::new();
    }

    if input.chars().any(|c| ('\u{0980}'..='\u{09FF}').contains(&c)) {
        let mapped: String = input.chars().map(map_bengali_char).collect();
        return cleanup_orphaned_vowels(&mapped);
    }

    let mut out = String::with_capacity(input.len() * 2);
    let chars: Vec<char> = input.chars().collect();
    let n = chars.len();
    let mut i = 0;

    while i < n {
        if chars[i].is_ascii_alphabetic() {
            let start = i;
            while i < n && chars[i].is_ascii_alphabetic() {
                i += 1;
            }
            if chars.get(i) == Some(&'-') {
                let mut k = i + 1;
                while k < n && chars[k].is_ascii_alphabetic() {
                    k += 1;
                }
                if k > i + 1 {
                    let first: String = chars[start..i].iter().collect();
                    let second: String = chars[i + 1..k].iter().collect();
                    let joined = format!("{}-{}", first.to_ascii_lowercase(), second.to_ascii_lowercase());
                    if matches!(joined.as_str(), "ama-ilon" | "ama-elon") {
                        out.push_str("ꯑꯃꯏꯂꯣꯟ");
                        i = k;
                        continue;
                    }
                }
            }
            let token: String = chars[start..i].iter().collect();
            out.push_str(&transliterate_word(&token));
        } else if chars[i].is_ascii_digit() {
            out.push(map_meetei_digit(chars[i]));
            i += 1;
        } else {
            match chars[i] {
                '?' => out.push('꫱'),
                ',' => out.push('꫰'),
                '.' => out.push('꯫'),
                other => {
                    if let Some(greek) = map_greek_char(other) {
                        out.push_str(greek);
                    } else {
                        out.push(other);
                    }
                }
            }
            i += 1;
        }
    }

    cleanup_orphaned_vowels(&out)
}

fn transliterate_word(token: &str) -> String {
    let lower = token.to_ascii_lowercase();
    if let Some(known) = lookup_dictionary_word(&lower) {
        return known.to_string();
    }

    let mut w = lower;
    // Common Manipuri phonetic roots
    w = w.replace("nung", "ꯅꯨꯡ");
    w = w.replace("khng", "ꯈꯡ");
    w = w.replace("thng", "ꯊꯡ");

    // Multi-letter clusters
    for (pat, rep) in [
        ("sch", "ꯁ꯭ꯀ"),
        ("tch", "ꯆ"),
        ("tion", "ꯁꯟ"),
        ("sion", "ꯁꯟ"),
        ("ight", "ꯑꯥꯏꯠ"),
        ("ous", "ꯑꯁ"),
        ("eeng", "ꯤꯡ"),
        ("iing", "ꯤꯡ"),
        ("yeng", "ꯌꯦꯡ"),
        ("eng", "ꯦꯡ"),
        ("ing", "ꫫꯡ"),
        ("wh", "ꯋ"),
        ("ck", "ꯛ"),
        ("qu", "ꯀ꯭ꯋ"),
        ("ph", "ꯐ"),
        ("ch", "ꯆ"),
        ("sh", "ꯁ"),
        ("th", "ꯊ"),
        ("dh", "ꯙ"),
        ("gh", "ꯘ"),
        ("jh", "ꯓ"),
        ("bh", "ꯚ"),
        ("kh", "ꯈ"),
    ] {
        w = w.replace(pat, rep);
    }

    // Soft/hard c
    let chars: Vec<char> = w.chars().collect();
    let mut c_fixed = String::with_capacity(w.len());
    for idx in 0..chars.len() {
        if chars[idx] == 'c' {
            let next = chars.get(idx + 1).copied().unwrap_or('\0');
            if matches!(next, 'e' | 'i' | 'y') {
                c_fixed.push('ꯁ');
            } else {
                c_fixed.push('ꯀ');
            }
        } else {
            c_fixed.push(chars[idx]);
        }
    }
    w = c_fixed;

    // Coda / syllable-final lolsum identification before consonants or end-of-word
    w = replace_coda_lolsum(&w);

    // Onset ng -> ꯉ
    w = w.replace("ng", "ꯉ");

    // Remaining single consonants
    for (pat, rep) in [
        ('k', 'ꯀ'),
        ('s', 'ꯁ'),
        ('l', 'ꯂ'),
        ('m', 'ꯃ'),
        ('p', 'ꯄ'),
        ('n', 'ꯅ'),
        ('t', 'ꯇ'),
        ('w', 'ꯋ'),
        ('y', 'ꯌ'),
        ('h', 'ꯍ'),
        ('g', 'ꯒ'),
        ('r', 'ꯔ'),
        ('b', 'ꯕ'),
        ('j', 'ꯖ'),
        ('d', 'ꯗ'),
        ('f', 'ꯐ'),
        ('v', 'ꯋ'),
        ('z', 'ꯖ'),
        ('q', 'ꯀ'),
    ] {
        w = w.replace(pat, &rep.to_string());
    }
    w = w.replace('x', "ꯛꯁ");

    // Initial independent vowels
    for (prefix, rep) in [
        ("yat", "ꯑꯦ"),
        ("yet", "ꯑꯦ"),
        ("ye", "ꯑꯦ"),
        ("aa", "ꯑꯥ"),
        ("ee", "ꯏ"),
        ("ii", "ꯏ"),
        ("ei", "ꯑꯩ"),
        ("ai", "ꯑꯥꯏ"),
        ("oi", "ꯑꯣꯏ"),
        ("ui", "ꯎꯏ"),
        ("ou", "ꯑꯧ"),
        ("au", "ꯑꯧ"),
        ("oo", "ꯎ"),
        ("a", "ꯑ"),
        ("i", "ꯏ"),
        ("e", "ꯏ"),
        ("u", "ꯎ"),
        ("o", "ꯑꯣ"),
    ] {
        if let Some(rest) = w.strip_prefix(prefix) {
            w = format!("{rep}{rest}");
            break;
        }
    }

    // Dependent Cheitap vowel signs
    for (pat, rep) in [
        ("yat", "ꯦ"),
        ("yet", "ꯦ"),
        ("ye", "ꯦ"),
        ("aii", "ꯥꯢ"),
        ("aai", "ꯥꯢ"),
        ("ai", "ꯥꯢ"),
        ("aa", "ꯥ"),
        ("ee", "ꯤ"),
        ("ii", "ꯤ"),
        ("ei", "ꯩ"),
        ("oi", "ꯣꯢ"),
        ("ui", "ꯨꯢ"),
        ("ou", "ꯧ"),
        ("au", "ꯧ"),
        ("oo", "ꯨ"),
        ("a", "ꯥ"),
        ("e", "ꯦ"),
        ("i", "ꫫ"),
        ("u", "ꯨ"),
        ("o", "ꯣ"),
    ] {
        w = w.replace(pat, rep);
    }

    w
}

fn replace_coda_lolsum(word: &str) -> String {
    let chars: Vec<char> = word.chars().collect();
    let n = chars.len();
    let mut out = String::with_capacity(word.len());
    let mut i = 0;

    let is_coda_boundary = |ch: Option<char>| -> bool {
        match ch {
            None => true,
            Some(c) => {
                (c.is_ascii_alphabetic() && !matches!(c, 'a' | 'e' | 'i' | 'o' | 'u' | 'y'))
                    || ('\u{ABC0}'..='\u{ABE2}').contains(&c)
                    || c.is_whitespace()
            }
        }
    };

    while i < n {
        if chars[i] == 'n' && i + 1 < n && chars[i + 1] == 'g' && is_coda_boundary(chars.get(i + 2).copied()) {
            out.push('ꯡ');
            i += 2;
            continue;
        }
        let next = chars.get(i + 1).copied();
        if is_coda_boundary(next) {
            let replaced = match chars[i] {
                'k' => Some('ꯛ'),
                'l' => Some('ꯜ'),
                'm' => Some('ꯝ'),
                'p' => Some('ꯞ'),
                'n' if next != Some('g') => Some('ꯟ'),
                't' => Some('ꯠ'),
                _ => None,
            };
            if let Some(coda) = replaced {
                out.push(coda);
                i += 1;
                continue;
            }
        }
        out.push(chars[i]);
        i += 1;
    }
    out
}

fn cleanup_orphaned_vowels(text: &str) -> String {
    let chars: Vec<char> = text.chars().collect();
    let mut out = String::with_capacity(text.len());
    let mut prev: Option<char> = None;

    for ch in chars {
        let is_cheitap = ('\u{ABE3}'..='\u{ABEA}').contains(&ch) || ch == '\u{ABEC}' || ch == '\u{AAEB}';
        if is_cheitap {
            let valid_base = prev
                .map(|p| ('\u{ABC0}'..='\u{ABE2}').contains(&p) || ('\u{AAE0}'..='\u{AAEA}').contains(&p))
                .unwrap_or(false);
            if !valid_base {
                out.push('ꯑ');
            }
        }
        out.push(ch);
        prev = Some(ch);
    }

    out.replace("ꯑꯤ", "ꯏ")
        .replace("ꯑꫫ", "ꯏ")
        .replace("ꯑꯨ", "ꯎ")
}

/// Converts Unicode Meetei Mayek text into Pukok Eeyek ASCII key sequences (`PukokEeyek.otf`).
/// Reorders short `inap` (`ꫫ`, key `'i'`) visually before its host consonant so syllables
/// like `ꯊꫫ` (*thi*) render identically to traditional Pukok orthography (`iz`).
pub fn convert_unicode_to_pukok(text: &str) -> String {
    let raw: Vec<char> = text
        .chars()
        .filter(|&ch| ch != '\u{25CC}' && ch != '\u{25CB}')
        .collect();
    let mut reordered = Vec::with_capacity(raw.len());
    for ch in raw {
        if ch == '\u{AAEB}' {
            if let Some(&prev) = reordered.last() {
                let is_consonant = (('ꯀ'..='ꯍ').contains(&prev) || prev == 'ꯐ')
                    || ('ꯒ'..='ꯚ').contains(&prev)
                    || ('\u{AAE2}'..='\u{AAEA}').contains(&prev);
                if is_consonant {
                    reordered.pop();
                    reordered.push(ch);
                    reordered.push(prev);
                    continue;
                }
            }
        }
        reordered.push(ch);
    }

    let mut out = String::with_capacity(text.len());
    for ch in reordered {
        match ch {
            // 18 core root letters
            'ꯀ' => out.push('k'),
            'ꯁ' => out.push('s'),
            'ꯂ' => out.push('l'),
            'ꯃ' => out.push('m'),
            'ꯄ' => out.push('p'),
            'ꯅ' => out.push('n'),
            'ꯆ' => out.push('c'),
            'ꯇ' => out.push('t'),
            'ꯈ' => out.push('x'),
            'ꯉ' => out.push('q'),
            'ꯊ' => out.push('z'),
            'ꯋ' => out.push('w'),
            'ꯌ' => out.push('y'),
            'ꯍ' => out.push('h'),
            'ꯎ' => out.push('u'),
            'ꯏ' => out.push('e'),
            'ꯐ' => out.push('f'),
            'ꯑ' => out.push('a'),
            // 9 Lom consonants
            'ꯒ' => out.push('g'),
            'ꯓ' => out.push('S'),
            'ꯔ' => out.push('r'),
            'ꯕ' => out.push('b'),
            'ꯖ' => out.push('j'),
            'ꯗ' => out.push('d'),
            'ꯘ' => out.push('G'),
            'ꯙ' => out.push('D'),
            'ꯚ' => out.push('v'),
            // 10 Lolsum codas
            'ꯛ' => out.push('K'),
            'ꯜ' => out.push('L'),
            'ꯝ' => out.push('M'),
            'ꯞ' => out.push('P'),
            'ꯟ' => out.push('N'),
            'ꯠ' => out.push('T'),
            'ꯡ' => out.push('Q'),
            'ꯢ' => out.push('E'),
            // 9 Cheitap vowel signs
            'ꯥ' => out.push('J'),
            'ꯤ' => out.push('I'),
            'ꫫ' => out.push('i'),
            'ꯦ' => out.push('Y'),
            'ꯩ' => out.push('C'),
            'ꯧ' => out.push('O'),
            'ꯣ' => out.push('o'),
            'ꯨ' => out.push('F'),
            'ꯪ' => out.push('H'),
            '꯭' => {}
            // Digits 0-9
            '꯰' => out.push('0'),
            '꯱' => out.push('1'),
            '꯲' => out.push('2'),
            '꯳' => out.push('3'),
            '꯴' => out.push('4'),
            '꯵' => out.push('5'),
            '꯶' => out.push('6'),
            '꯷' => out.push('7'),
            '꯸' => out.push('8'),
            '꯹' => out.push('9'),
            // Punctuation & Khutam
            '=' => out.push(':'),
            '+' => out.push('/'),
            '-' => out.push('*'),
            '*' => out.push('*'),
            '/' => out.push('|'),
            '꯫' | '꫱' => out.push(';'),
            '꫰' => out.push(','),
            'ꫲ' => out.push('#'),
            '꯬' | '\u{AAEC}'..='\u{AAF6}' => {}
            other => out.push(other),
        }
    }
    out
}

fn lookup_dictionary_word(lower: &str) -> Option<&'static str> {
    match lower {
        "sllk" => Some("ꯁꯥꯅꯥꯃꯍꯤ ꯂꯥꯏꯅꯤꯡ ꯂꯤꯆꯠ ꫰ ꯀꯪꯂꯩꯄꯥꯛ"),
        "sanamahee" | "sanamahi" => Some("ꯁꯥꯅꯥꯃꯍꯤ"),
        "sanamahe" => Some("ꯁꯅꯥꯃꯍꯤ"),
        "laining" => Some("ꯂꯥꯏꯅꯤꯡ"),
        "leechat" | "lichat" => Some("ꯂꯤꯆꯠ"),
        "kangleipak" => Some("ꯀꯪꯂꯩꯄꯥꯛ"),
        "kangleicha" => Some("ꯀꯪꯂꯩꯆꯥ"),
        "laileipak" => Some("ꯂꯥꯢꯂꯩꯄꯥꯛ"),
        "khoimu" => Some("ꯈꯣꯢꯃꯨ"),
        "wahanthok" => Some("ꯋꯥꯍꯟꯊꯣꯛ"),
        "eikhoi" => Some("ꯑꯩꯈꯣꯢ"),
        "ama" => Some("ꯑꯃ"),
        "amailon" | "amaelon" => Some("ꯑꯃꯏꯂꯣꯟ"),
        "ilon" | "elon" => Some("ꯏꯂꯣꯟ"),
        "puya" => Some("ꯄꯨꯌꯥ"),
        "puyas" => Some("ꯄꯨꯌꯥꯁꯤꯡ"),
        "pukok" => Some("ꯄꯨꯀꯣꯛ"),
        "wakoklon" => Some("ꯋꯥꯀꯣꯛꯂꯣꯟ"),
        "heelel" | "hilel" => Some("ꯍꯤꯂꯦꯜ"),
        "thilel" => Some("ꯊꫫꯂꯦꯜ"),
        "salai" => Some("ꯁꯥꯂꯥꯢ"),
        "meetei" | "meitei" | "metei" => Some("ꯃꯤꯇꯩ"),
        "meeteilon" => Some("ꯃꯤꯇꯩꯂꯣꯟ"),
        "meeteilol" => Some("ꯃꯤꯇꯩꯂꯣꯜ"),
        "mayek" => Some("ꯃꯌꯦꯛ"),
        "manipur" | "maneepur" => Some("ꯃꯅꯤꯄꯨꯔ"),
        "philosophy" => Some("ꯋꯥꯈꯜꯂꯣꯟ"),
        "history" => Some("ꯄꯨꯋꯥꯔꯤ"),
        "culture" | "tradition" | "heritage" | "chatnabi" => Some("ꯆꯠꯅꯕꯤ"),
        "wisdom" => Some("ꯂꯧꯁꯤꯡ"),
        "wakhallon" => Some("ꯋꯥꯈꯜꯂꯣꯟ"),
        "wakhal" => Some("ꯋꯥꯈꯜ"),
        "pukning" | "pukneeng" => Some("ꯄꯨꯛꯅꯤꯡ"),
        "warol" => Some("ꯋꯥꯔꯣꯜ"),
        "wareng" => Some("ꯋꯥꯔꯦꯡ"),
        "article" => Some("ꯋꯥꯔꯦꯡ"),
        "articles" => Some("ꯋꯥꯔꯦꯡꯁꯤꯡ"),
        "author" => Some("ꯑꯏꯕ"),
        "manuscript" => Some("ꯄꯨꯌꯥ"),
        "manuscripts" => Some("ꯄꯨꯌꯥꯁꯤꯡ"),
        "pakhangba" => Some("ꯄꯥꯈꯪꯕ"),
        "leishemba" => Some("ꯂꯩꯁꯦꯝꯕ"),
        "khurumjari" => Some("ꯈꯨꯔꯨꯝꯖꯔꯤ"),
        "thagatchari" => Some("ꯊꯥꯒꯠꯆꯔꯤ"),
        "nungai" => Some("ꯅꯨꯡꯉꯥꯏ"),
        "nungshi" => Some("ꯅꯨꯡꯁꯤ"),
        "taibang" => Some("ꯇꯥꯏꯕꯪ"),
        "malem" => Some("ꯃꯥꯂꯦꯝ"),
        "punshi" => Some("ꯄꯨꯟꯁꯤ"),
        "meeoiba" => Some("ꯃꯤꯑꯣꯏꯕ"),
        "amasung" => Some("ꯑꯃꯁꯨꯡ"),
        "sougatpa" => Some("ꯁꯧꯒꯠꯄ"),
        _ => None,
    }
}

fn map_meetei_digit(ch: char) -> char {
    match ch {
        '0' => '꯰',
        '1' => '꯱',
        '2' => '꯲',
        '3' => '꯳',
        '4' => '꯴',
        '5' => '꯵',
        '6' => '꯶',
        '7' => '꯷',
        '8' => '꯸',
        '9' => '꯹',
        other => other,
    }
}

fn map_greek_char(ch: char) -> Option<&'static str> {
    match ch {
        'Α' | 'α' => Some("ꯑ"),
        'Β' | 'β' => Some("ꯕ"),
        'Γ' | 'γ' => Some("ꯒ"),
        'Δ' | 'δ' => Some("ꯗ"),
        'Θ' | 'θ' => Some("ꯊ"),
        'Ι' | 'ι' => Some("ꯏ"),
        'Κ' | 'κ' => Some("ꯀ"),
        'Λ' | 'λ' => Some("ꯂ"),
        'Μ' | 'μ' => Some("ꯃ"),
        'Ν' | 'ν' => Some("ꯅ"),
        'Ο' | 'ο' | 'Ω' | 'ω' => Some("ꯑꯣ"),
        'Π' | 'π' => Some("ꯄ"),
        'Ρ' | 'ρ' => Some("ꯔ"),
        'Σ' | 'σ' | 'ς' => Some("ꯁ"),
        'Τ' | 'τ' => Some("ꯇ"),
        'Υ' | 'υ' => Some("ꯎ"),
        'Φ' | 'φ' => Some("ꯐ"),
        'Χ' | 'χ' => Some("ꯈ"),
        _ => None,
    }
}

fn map_bengali_char(ch: char) -> char {
    match ch {
        'ক' => 'ꯀ', 'খ' => 'ꯈ', 'গ' => 'ꯒ', 'ঘ' => 'ꯘ', 'ঙ' => 'ꯉ',
        'চ' | 'ছ' => 'ꯆ', 'জ' => 'ꯖ', 'ঝ' => 'ꯓ', 'ঞ' | 'ন' => 'ꯅ',
        'ট' | 'ত' => 'ꯇ', 'ঠ' | 'থ' => 'ꯊ', 'ড' | 'দ' => 'ꯗ', 'ঢ' | 'ধ' => 'ꯙ',
        'ণ' => 'ꯟ', 'প' => 'ꯄ', 'ফ' => 'ꯐ', 'ব' => 'ꯕ', 'ভ' => 'ꯚ', 'ম' => 'ꯃ',
        'য' | 'য়' => 'ꯌ', 'র' | 'ড়' | 'ঢ়' => 'ꯔ', 'ল' => 'ꯂ', 'ৱ' => 'ꯋ',
        'শ' | 'ষ' | 'স' => 'ꯁ', 'হ' => 'ꯍ', 'ৎ' => 'ꯠ',
        'অ' => 'ꯑ', 'ই' | 'ঈ' => 'ꯏ', 'উ' | 'ঊ' => 'ꯎ',
        'া' => 'ꯥ', 'ি' => 'ꫫ', 'ী' => 'ꯤ', 'ু' | 'ূ' => 'ꯨ',
        'ে' => 'ꯦ', 'ৈ' => 'ꯩ', 'ো' => 'ꯣ', 'ৌ' => 'ꯧ',
        'ং' => 'ꯪ', 'ঃ' => '꯬', '্' => '꯭', '।' => '꯫',
        '?' => '꫱', ',' => '꫰',
        '০' => '꯰', '১' => '꯱', '২' => '꯲', '৩' => '꯳', '৪' => '꯴',
        '৫' => '꯵', '৬' => '꯶', '৭' => '꯷', '৮' => '꯸', '৯' => '꯹',
        other => other,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn transliterates_words_and_preserves_markdown_urls() {
        let md = "# Puya\n\n![cover](images/puya.jpg)\n\nSanamahee Kangleipak.";
        let meetei = translate_markdown(md, ScriptMode::Meetei);
        assert!(meetei.contains("!["));
        assert!(meetei.contains("](images/puya.jpg)"));
        assert!(meetei.contains("ꯄꯨꯌꯥ"));
        assert!(meetei.contains("ꯀꯪꯂꯩꯄꯥꯛ"));

        let pukok = convert_unicode_to_pukok("ꯀꯥ");
        assert_eq!(pukok, "kJ");
        let wakoklon = translate_plain("Wakoklon Heelel Thilel Salai Ama-ilon Pukok Puya", ScriptMode::Pukok);
        assert_eq!(wakoklon, "wJkoKloN hIlYL izlYL sJlJE ameloN pFkoK pFyJ");
        assert_eq!(translate_plain("wareng", ScriptMode::Pukok), "wJrYQ");
        assert_eq!(translate_plain("2026-09-22", ScriptMode::Pukok), "2026*09*22");
        assert_eq!(ScriptMode::from_param("meetei"), ScriptMode::Pukok);
        assert_eq!(ScriptMode::from_param("pukok"), ScriptMode::Pukok);
    }
}

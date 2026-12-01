/// Meetei Mayek Script Translation & Transliteration Engine
/// Faithfully ported from web/src/services/meeteiMayekService.ts
class MeeteiMayekService {
  static const Map<String, String> bengaliToMeeteiMap = {
    'ক': 'ꯀ', 'খ': 'ꯈ', 'গ': 'ꯒ', 'ঘ': 'ꯘ', 'ঙ': 'ꯉ',
    'চ': 'ꯆ', 'ছ': 'ꯆ', 'জ': 'ꯖ', 'ঝ': 'ꯓ', 'ঞ': 'ꯅ',
    'ট': 'ꯇ', 'ঠ': 'ꯊ', 'ড': 'ꯗ', 'ঢ': 'ꯙ', 'ণ': 'ꯟ',
    'ত': 'ꯇ', 'থ': 'ꯊ', 'দ': 'ꯗ', 'ধ': 'ꯙ', 'ন': 'ꯅ',
    'প': 'ꯄ', 'ফ': 'ꯐ', 'ব': 'ꯕ', 'ভ': 'ꯚ', 'ম': 'ꯃ',
    'য': 'ꯌ', 'র': 'ꯔ', 'ল': 'ꯂ', 'ৱ': 'ꯋ', 'শ': 'ꯁ',
    'ষ': 'ꯁ', 'স': 'ꯁ', 'হ': 'ꯍ', 'ড়': 'ꯔ', 'ঢ়': 'ꯔ',
    'য়': 'ꯌ', 'ৎ': 'ꯠ',
    // Vowels independent
    'অ': 'ꯑ', 'আ': 'ꯑꯥ', 'ই': 'ꯏ', 'ঈ': 'ꯏ', 'উ': 'ꯎ', 'ঊ': 'ꯎ',
    'ঋ': 'ꯔꯤ', 'এ': 'ꯑꯦ', 'ঐ': 'ꯑꯩ', 'ও': 'ꯑꯣ', 'ঔ': 'ꯑꯧ',
    // Matras / Vowel signs
    'া': 'ꯥ', 'ি': 'ꫫ', 'ী': 'ꯤ', 'ু': 'ꯨ', 'ূ': 'ꯨ',
    'ৃ': 'ꯔꯤ', 'ে': 'ꯦ', 'ৈ': 'ꯩ', 'ো': 'ꯣ', 'ৌ': 'ꯧ',
    'ং': 'ꯪ', 'ঃ': '꯬', '্': '꯭',
    // Punctuation & digits
    '।': '꯫', '॥': '꯫꯫',
    '?': '꫱', ',': '꫰',
    '০': '꯰', '১': '꯱', '২': '꯲', '৩': '꯳', '৪': '꯴',
    '৫': '꯵', '৬': '꯶', '৭': '꯷', '৮': '꯸', '৯': '꯹',
  };

  static const Map<String, String> extendedVocabulary = {
    // SLLK & Canonical Puya Manuscript Terms
    "sllk": "ꯁꯥꯅꯥꯃꯍꯤ  ꯂꯥꯏꫫꯅꯡ  ꯂꯤꯆꯠ ꫰  ꯀꯪꯂꯩꯄꯥꯛ",
    "sanamahee": "ꯁꯥꯅꯥꯃꯍꯤ",
    "kangleipak": "ꯀꯪꯂꯩꯄꯥꯛ",
    "puya": "ꯄꯨꯌꯥ",
    "puyas": "ꯄꯨꯌꯥꯁꯤꯡ",
    "pukok": "ꯄꯨꯀꯣꯛ",
    "wakoklon": "ꯋꯥꯀꯣꯛꯂꯣꯟ",
    "hilel": "ꯍꯤꯂꯦꯜ",
    "thilel": "ꯊꯤꯂꯦꯜ",
    "salai": "ꯁꯥꯂꯥꯢ",
    "eelon": "ꯏꯂꯣꯟ",
    "eeyek": "ꯏꯌꯦꯛ",
    "eepi": "ꯏꯄꯤ",
    "eepe": "ꯏꯄꯦ",
    "cheitap": "ꯆꯩꯇꯥꯞ",
    "lolsum": "ꯂꯣꯜꯁꯨꯝ",
    "khutam": "ꯈꯨꯇꯝ",
    // Common Structural & Editorial Terms
    "introduction": "ꯑꯍꯥꯟꯕ ꯋꯥꯔꯣꯜ",
    "section": "ꯁꯔꯨꯛ",
    "conclusion": "ꯋꯥꯔꯣꯢꯁꯤꯟ",
    "summary": "ꯇꯦꯟꯊꯛ",
    "overview": "ꯃꯤꯠꯌꯦꯡ",
    "philosophy": "ꯋꯥꯈꯜꯂꯣꯟ",
    "wisdom": "ꯂꯧꯁꯤꯡ",
    "ancient": "ꯑꯔꯤꯕ",
    "manuscript": "ꯄꯨꯌꯥ",
    "manuscripts": "ꯄꯨꯌꯥꯁꯤꯡ",
    "history": "ꯄꯨꯋꯥꯔꯤ",
    "culture": "ꯆꯠꯅꯕꯤ",
    "tradition": "ꯆꯠꯅꯕꯤ",
    "time": "ꯃꯇꯝ",
    "life": "ꯄꯨꯟꯁꯤ",
    "nature": "ꯃꯍꯧꯁꯥ",
    "human": "ꯃꯤꯑꯣꯏꯕ",
    "world": "ꯃꯥꯂꯦꯝ",
    "universe": "ꯇꯥꯏꯕꯪ",
    "language": "ꯂꯣꯟ",
    "script": "ꯃꯌꯦꯛ",
    "science": "ꯁꯥꯏꯟꯁ",
    "technology": "ꯇꯦꯛꯅꯣꯂꯣꯖꯤ",
    "engineering": "ꯏꯟꯖꯤꯅꯤꯌꯔꯤꯡ",
    "architecture": "ꯑꯥꯔꯀꯤꯇꯦꯛꯆꯔ",
    "article": "ꯋꯥꯔꯦꯡ",
    "articles": "ꯋꯥꯔꯦꯡꯁꯤꯡ",
    "author": "ꯑꯏꯕ",
    "date": "ꯇꯥꯡ",
    "read": "ꯄꯥꯕ",
    "reading": "ꯄꯥꯕ",
    "write": "ꯏꯕ",
    "writing": "ꯏꯕ",
    "minute": "ꯃꯤꯅꯤꯠ",
    "minutes": "ꯃꯤꯅꯤꯠ",
    "hour": "ꯄꯨꯡ",
    "hours": "ꯄꯨꯡꯁꯤꯡ",
    "day": "ꯅꯨꯃꯤꯠ",
    "days": "ꯅꯨꯃꯤꯠꯁꯤꯡ",
    "year": "ꯆꯍꯤ",
    "years": "ꯆꯍꯤꯁꯤꯡ",
    "moment": "ꯃꯤꯀꯨꯞ",
    "moments": "ꯃꯤꯀꯨꯞꯁꯤꯡ",
    "second": "ꯁꯦꯀꯦꯟꯗ",
    "seconds": "ꯁꯦꯀꯦꯟꯗꯁꯤꯡ",
    "simplicity": "ꯂꯥꯏꯕ",
    "reliability": "ꯊꯥꯖꯕ ꯌꯥꯕ",
    "prerequisite": "ꯃꯔꯨꯑꯣꯏꯕ ꯇꯥꯡꯀꯛ",
    "fast": "ꯌꯥꯡꯕ",
    "portable": "ꯄꯨꯕ ꯌꯥꯕ",
    "standard": "ꯁ꯭ꯇꯦꯟꯗꯔꯗ",
    "serverless": "ꯁꯔꯚꯔꯂꯦꯁ",
    "headless": "ꯍꯦꯗꯂꯦꯁ",
    "markdown": "ꯃꯥꯔꯛꯗꯥꯎꯟ",
    "bold": "ꯃꯣꯇꯥ",
    "italics": "ꯏꯇꯥꯂꯤꯛ",
    "quotes": "ꯈꯣꯟꯊꯣꯛ",
    "tables": "ꯇꯦꯕꯜꯁꯤꯡ",
    "key": "ꯃꯔꯨ",
    "description": "ꯁꯟꯗꯣꯛꯅ ꯇꯥꯛꯄ",
    "idea": "ꯋꯥꯈꯜꯂꯣꯟ",
    "core": "ꯃꯔꯨꯑꯣꯏꯕ",
    "support": "ꯁꯧꯒꯠꯄ",
    "featured": "ꯃꯔꯨꯑꯣꯏꯕ",
    "general": "ꯃꯌꯥꯝ",
    "duration": "ꯃꯇꯝꯒꯤ ꯃꯇꯝ",
    "subjective": "ꯁꯕꯖꯦꯛꯇꯤꯚ",
    "objective": "ꯑꯣꯕꯖꯦꯛꯇꯤꯚ",
    "chronological": "ꯃꯇꯝꯒꯤ ꯃꯇꯨꯡ ꯏꯟꯅ",
    "physics": "ꯐꯤꯖꯤꯛꯁ",
    "versus": "ꯃꯥꯌꯣꯛꯇ",
    "vs": "ꯃꯥꯌꯣꯛꯇ",
    "vs.": "ꯃꯥꯌꯣꯛꯇ꯫",
    "phenomenological": "ꯐꯦꯅꯣꯃꯦꯅꯣꯂꯣꯖꯤꯀꯦꯜ",
    "consciousness": "ꯋꯥꯈꯜ",
    "constructs": "ꯁꯦꯝꯃꯤ",
    "construct": "ꯁꯦꯝꯕ",
    "illusion": "ꯑꯔꯥꯟꯕ ꯃꯤꯠꯌꯦꯡ",
    "temporal": "ꯃꯇꯝꯒꯤ",
    "flow": "ꯏꯆꯦꯜ",
    "why": "ꯀꯔꯤꯒꯤ",
    "stretch": "ꯂꯤꯡꯕ",
    "fly": "ꯄꯥꯏꯕ",
    "flies": "ꯄꯥꯏ",
    "often": "ꯀꯌꯥꯔꯛ",
    "measured": "ꯆꯥꯡ ꯌꯦꯡꯕ",
    "cold": "ꯑꯔꯤꯡꯕ",
    "mechanical": "ꯃꯦꯀꯥꯅꯤꯀꯦꯜ",
    "indifference": "ꯃꯤꯠꯌꯦꯡ ꯂꯩꯇꯕ",
    "quartz": "ꯀ꯭ꯋꯥꯔꯠꯖ",
    "oscillator": "ꯑꯣꯁꯤꯂꯦꯇꯔ",
    "vibrating": "ꯋꯥꯏꯕ꯭ꯔꯦꯇꯤꯡ",
    "times": "ꯃꯇꯝꯁꯤꯡ",
    "per": "ꯈꯨꯗꯤꯡꯒꯤ",
    "cesium": "ꯁꯤꯖꯤꯌꯝ",
    "atomic": "ꯑꯦꯇꯣꯃꯤꯛ",
    "clock": "ꯄꯨꯡ",
    "registering": "ꯔꯦꯖꯤꯁꯇꯔ ꯇꯧꯕ",
    "transition": "ꯍꯣꯡꯂꯛꯄ",
    "frequencies": "ꯐ꯭ꯔꯤꯛꯋꯦꯟꯁꯤꯁꯤꯡ",
    "energy": "ꯁꯛꯇꯤ",
    "states": "ꯐꯤꯚꯝꯁꯤꯡ",
    "inhabited": "ꯂꯩꯔꯛꯈꯤ",
    "live": "ꯍꯤꯡꯕ",
    "inside": "ꯃꯅꯨꯡꯗ",
    "elastic": "ꯏꯂꯥꯁꯇꯤꯛ",
    "psychological": "ꯋꯥꯈꯜꯂꯣꯟꯒꯤ",
    "expands": "ꯆꯥꯎꯈꯠꯄ",
    "during": "ꯃꯇꯝꯗ",
    "intense": "ꯀꯟꯅ",
    "focus": "ꯃꯤꯠꯌꯦꯡ",
    "fear": "ꯀꯤꯕ",
    "evaporates": "ꯃꯥꯡꯈꯤꯕ",
    "periods": "ꯃꯇꯝꯁꯤꯡ",
    "routine": "ꯅꯨꯃꯤꯠ ꯈꯨꯗꯤꯡꯒꯤ",
    "arnold": "ꯑꯥꯔꯅꯣꯜꯗ",
    "cd": "ꯁꯤꯗꯤ",
    "st": "ꯁꯦꯟꯠ",
    "augustine": "ꯑꯣꯒꯁ꯭ꯇꯤꯟ",
    "confessions": "ꯋꯥꯁꯛ",
    "chronos": "ꯈ꯭ꯔꯣꯅꯣꯁ",
    "kairos": "ꯀꯥꯏꯔꯣꯁ",
    "greeks": "ꯒ꯭ꯔꯤꯛꯁꯤꯡ",
    "greek": "ꯒ꯭ꯔꯤꯛ",
    "distinct": "ꯇꯣꯉꯥꯟꯕ",
    "dimensions": "ꯃꯥꯏꯀꯩꯁꯤꯡ",
    "dimension": "ꯃꯥꯏꯀꯩ",
    "memory": "ꯅꯤꯡꯁꯤꯡꯕ",
    "emotional": "ꯄꯨꯛꯅꯤꯡꯒꯤ",
    "experience": "ꯑꯦꯛꯁꯄꯔꯤꯌꯦꯟꯁ",
    "experiences": "ꯑꯦꯛꯁꯄꯔꯤꯌꯦꯟꯁꯁꯤꯡ",
    "between": "ꯃꯔꯛꯇ",
    "from": "ꯗꯒꯤ",
    "to": "ꯗ",
    "in": "ꯗ",
    "of": "ꯒꯤ",
    "for": "ꯒꯤꯗꯃꯛ",
    "with": "ꯒ ꯂꯣꯏꯅꯅ",
    "the": "ꯑꯗꯨ",
    "and": "ꯑꯃꯁꯨꯡ",
    "is": "ꯑꯣꯏ",
    "are": "ꯑꯣꯏꯔꯤ",
    "we": "ꯑꯩꯈꯣꯏ",
    "you": "ꯅꯍꯥꯛ",
    "they": "ꯃꯈꯣꯏ",
    "he": "ꯃꯍꯥꯛ",
    "she": "ꯃꯍꯥꯛ",
    "it": "ꯃꯁꯤ",
    "this": "ꯃꯁꯤ",
    "that": "ꯃꯗꯨ",
    "what": "ꯀꯔꯤ",
    "when": "ꯀꯗꯥꯏꯗ",
    "where": "ꯀꯗꯥꯏꯗ",
    "who": "ꯀꯅꯥ",
    "how": "ꯀꯔꯝꯅ",
    "all": "ꯄꯨꯝꯅꯃꯛ",
    "no": "ꯅꯠꯇꯦ",
    "not": "ꯅꯠꯇꯦ",
    "yes": "ꯍꯣꯏ",
    "if": "ꯀꯔꯤꯒꯨꯝꯕ",
    "then": "ꯑꯗꯨꯗꯤ",
    "me": "ꯑꯩꯉꯣꯟꯗ",
    "my": "ꯑꯩꯒꯤ",
    "him": "ꯃꯍꯥꯛꯄꯨ",
    "his": "ꯃꯍꯥꯛꯀꯤ",
    "her": "ꯃꯍꯥꯛꯀꯤ",
    "one": "ꯑꯃ",
    "two": "ꯑꯅꯤ",
    "three": "ꯑꯍꯨꯝ",
    "four": "ꯃꯔꯤ",
    "five": "ꯃꯉꯥ",
    "six": "ꯇꯔꯨꯛ",
    "seven": "ꯇꯔꯦꯠ",
    "eight": "ꯅꯤꯄꯥꯟ",
    "nine": "ꯃꯄꯥꯟ",
    "ten": "ꯇꯔꯥ",
  // Cheishing (Traditional Number System & Counting Scale)
    "cheishing": "ꯆꯩꯁꯤꯡ",
    "thiba": "ꯊꯤꯕ",
    "ama": "ꯑꯃ",
    "ani": "ꯑꯅꯤ",
    "ahum": "ꯑꯍꯨꯝ",
    "mari": "ꯃꯔꯤ",
    "manga": "ꯃꯉꯥ",
    "taruk": "ꯇꯔꯨꯛ",
    "taret": "ꯇꯔꯦꯠ",
    "nipal": "ꯅꯤꯄꯥꯜ",
    "nipan": "ꯅꯤꯄꯥꯟ",
    "mapal": "ꯃꯄꯥꯜ",
    "mapan": "ꯃꯄꯥꯟ",
    "tara": "ꯇꯔꯥ",
    "cha": "ꯆꯥ",
    "hundred": "ꯆꯥ",
    "leeshing": "ꯂꯤꯁꯤꯡ",
    "thousand": "ꯂꯤꯁꯤꯡ",
    "leecha": "ꯂꯤꯆꯥ",
    "lakh": "ꯂꯤꯆꯥ",
    "leepun": "ꯂꯤꯄꯨꯟ",
    "crore": "ꯂꯤꯄꯨꯟ",
    "leepot": "ꯂꯤꯄꯣꯠ",
    "billion": "ꯂꯤꯄꯣꯠ",
    "leekei": "ꯂꯤꯀꯩ",
    "trillion": "ꯂꯤꯀꯩ ꯇꯔꯥ",
    "puu": "ꯄꯨ",
    "puu ama": "ꯄꯨ ꯑꯃ",
  // Months
    "january": "ꯖꯥꯅꯨꯋꯥꯔꯤ",
    "february": "ꯐꯦꯕ꯭ꯔꯨꯋꯥꯔꯤ",
    "march": "ꯃꯥꯔꯆ",
    "april": "ꯑꯦꯞꯔꯤꯜ",
    "may": "ꯃꯦ",
    "june": "ꯖꯨꯟ",
    "july": "ꯖꯨꯂꯥꯏ",
    "august": "ꯑꯣꯒꯁ꯭ꯠ",
    "september": "ꯁꯦꯞꯇꯦꯝꯕꯔ",
    "october": "ꯑꯣꯛꯇꯣꯕꯔ",
    "november": "ꯅꯣꯚꯦꯝꯕꯔ",
    "december": "ꯗꯤꯁꯦꯝꯕꯔ",
  // Days of week
    "sunday": "ꯅꯣꯡꯃꯥꯏꯖꯤꯡ",
    "monday": "ꯅꯤꯡꯊꯧꯀꯥꯕ",
    "tuesday": "ꯂꯩꯄꯥꯛꯄꯣꯛꯄ",
    "wednesday": "ꯌꯨꯝꯁꯀꯩꯁꯥ",
    "thursday": "ꯁꯒꯣꯜꯁꯦꯟ",
    "friday": "ꯏꯔꯥꯏ",
    "saturday": "ꯊꯥꯡꯖ",
  };

  static const Map<String, String> commonPhoneticWords = {
    // Common greetings & questions
    "ei": "ꯑꯩ",
    "khngebo": "ꯈꯡꯉꯦꯕꯣ",
    "khangebo": "ꯈꯡꯉꯦꯕꯣ",
    "khnge": "ꯈꯡꯉꯦ",
    "khange": "ꯈꯡꯉꯦ",
    "khngdrabo": "ꯈꯡꯗꯔꯥꯕꯣ",
    "khangdrabo": "ꯈꯡꯗꯔꯥꯕꯣ",
    "khngdraba": "ꯈꯡꯗꯔꯥꯕ",
    "khangdraba": "ꯈꯡꯗꯔꯥꯕ",
    "khngde": "ꯈꯡꯗꯦ",
    "khangde": "ꯈꯡꯗꯦ",
    "khngdre": "ꯈꯡꯗ꯭ꯔꯦ",
    "khangdre": "ꯈꯡꯗ꯭ꯔꯦ",
    "khngba": "ꯈꯡꯕ",
    "khangba": "ꯈꯡꯕ",
    "khngi": "ꯈꯡꯉꫫ",
    "khangi": "ꯈꯡꯉꫫ",
    "khngibo": "ꯈꯡꯉꫫꯕꯣ",
    "khangibo": "ꯈꯡꯉꫫꯕꯣ",
    "khngle": "ꯈꯡꯂꯦ",
    "khangle": "ꯈꯡꯂꯦ",
    "khngledo": "ꯈꯡꯂꯦꯗꯣ",
    "khangledo": "ꯈꯡꯂꯦꯗꯣ",
    "khngliba": "ꯈꯡꯂꫫꯕ",
    "khangliba": "ꯈꯡꯂꫫꯕ",
    "khnglibo": "ꯈꯡꯂꫫꯕꯣ",
    "khanglibo": "ꯈꯡꯂꫫꯕꯣ",
    "khngjaribo": "ꯈꯡꯖꯔꫫꯕꯣ",
    "khangjaribo": "ꯈꯡꯖꯔꫫꯕꯣ",
    "khngjare": "ꯈꯡꯖꯔꯦ",
    "khangjare": "ꯈꯡꯖꯔꯦ",
    "angang": "ꯑꯉꯥꯡ",
    "kmdwrige": "ꯀꯃꯗꯧꯔꫫꯒꯦ",
    "kamdwrige": "ꯀꯃꯗꯧꯔꫫꯒꯦ",
    "kamdourige": "ꯀꯃꯗꯧꯔꫫꯒꯦ",
    "kmdwri": "ꯀꯃꯗꯧꯔꫫ",
    "kamdouri": "ꯀꯃꯗꯧꯔꫫ",
    "kmdwre": "ꯀꯃꯗꯧꯔꯦ",
    "kamdoure": "ꯀꯃꯗꯧꯔꯦ",
    "kmdwba": "ꯀꯃꯗꯧꯕ",
    "kamdouba": "ꯀꯃꯗꯧꯕ",
    "kamdwba": "ꯀꯃꯗꯧꯕ",
    "kmdwribo": "ꯀꯃꯗꯧꯔꫫꯕꯣ",
    "kamdouribo": "ꯀꯃꯗꯧꯔꫫꯕꯣ",
    "karamba": "ꯀꯔꯝꯕ",
    "karamna": "ꯀꯔꯝꯅ",
    "karmna": "ꯀꯔꯝꯅ",
    "kari": "ꯀꯔꫫ",
    "karigi": "ꯀꯔꫫꯒꫫ",
    "kanano": "ꯀꯅꯥꯅꯣ",
    "kana": "ꯀꯅꯥ",
    "kadaida": "ꯀꯗꯥꯏꯗ",
    "nungaiiribo": "ꯅꯨꯡꯉꯥꯏꯔꫫꯕꯣ",
    "nungairibo": "ꯅꯨꯡꯉꯥꯏꯔꫫꯕꯣ",
    "nungairiibo": "ꯅꯨꯡꯉꯥꯏꯔꫫꯕꯣ",
    "nungaireebo": "ꯅꯨꯡꯉꯥꯏꯔꯤꯕꯣ",
    "nungaijaribo": "ꯅꯨꯡꯉꯥꯏꯖꯔꫫꯕꯣ",
    "nungaijareebo": "ꯅꯨꯡꯉꯥꯏꯖꯔꯤꯕꯣ",
    "nungaijare": "ꯅꯨꯡꯉꯥꯏꯖꯔꯦ",
    "nungaire": "ꯅꯨꯡꯉꯥꯏꯔꯦ",
    "nungairi": "ꯅꯨꯡꯉꯥꯏꯔꫫ",
    "nungairee": "ꯅꯨꯡꯉꯥꯏꯔꯤ",
    "nungairiba": "ꯅꯨꯡꯉꯥꯏꯔꫫꯕ",
    "nungaireeba": "ꯅꯨꯡꯉꯥꯏꯔꯤꯕ",
    "nungai": "ꯅꯨꯡꯉꯥꯏ",
    "nungshiba": "ꯅꯨꯡꯁꫫꯕ",
    "nungsheeba": "ꯅꯨꯡꯁꯤꯕ",
    "nungshi": "ꯅꯨꯡꯁꫫ",
    "nungshee": "ꯅꯨꯡꯁꯤ",
    "nungshiribi": "ꯅꯨꯡꯁꫫꯔꫫꯕꫫ",
    "nungsheereebee": "ꯅꯨꯡꯁꯤꯔꯤꯕꯤ",
    "nungshiriba": "ꯅꯨꯡꯁꫫꯔꫫꯕ",
    "nungsheereeba": "ꯅꯨꯡꯁꯤꯔꯤꯕ",
    "pukning": "ꯄꯨꯛꯅꫫꯡ",
    "pukneeng": "ꯄꯨꯛꯅꯤꯡ",
    "pukninggi": "ꯄꯨꯛꯅꫫꯡꯒꫫ",
    "pukneenggi": "ꯄꯨꯛꯅꯤꯡꯒꯤ",
    "warol": "ꯋꯥꯔꯣꯜ",
    "warolshing": "ꯋꯥꯔꯣꯜꯁꯤꯡ",
    "wakhallon": "ꯋꯥꯈꯜꯂꯣꯟ",
    "wakhal": "ꯋꯥꯈꯜ",
    "chakhum": "ꯆꯥꯈꯨꯝ",
    "yum": "ꯌꯨꯝ",
    "yumnak": "ꯌꯨꯝꯅꯥꯛ",
    "laishang": "ꯂꯥꯏꯁꯪ",
    "leibak": "ꯂꯩꯕꯥꯛ",
    "thabak": "ꯊꯕꯥꯛ",
    "singtha": "ꯁꫫꯡꯊ",
    "seengtha": "ꯁꯤꯡꯊ",
    "haiba": "ꯍꯥꯏꯕ",
    "hainingba": "ꯍꯥꯏꯅꫫꯡꯕ",
    "haineengba": "ꯍꯥꯏꯅꯤꯡꯕ",
    "haire": "ꯍꯥꯏꯔꯦ",
    "hairi": "ꯍꯥꯏꯔꫫ",
    "hairee": "ꯍꯥꯏꯔꯤ",
    "toure": "ꯇꯧꯔꯦ",
    "touba": "ꯇꯧꯕ",
    "tourige": "ꯇꯧꯔꫫꯒꯦ",
    "toureege": "ꯇꯧꯔꯤꯒꯦ",
    "touri": "ꯇꯧꯔꫫ",
    "touree": "ꯇꯧꯔꯤ",
    "twrige": "ꯇꯧꯔꫫꯒꯦ",
    "twreege": "ꯇꯧꯔꯤꯒꯦ",
    "twba": "ꯇꯧꯕ",
    "twri": "ꯇꯧꯔꫫ",
    "twree": "ꯇꯧꯔꯤ",
    "dwge": "ꯗꯧꯒꯦ",
    "douge": "ꯗꯧꯒꯦ",
    "taibang": "ꯇꯥꯏꯕꯪ",
    "malem": "ꯃꯥꯂꯦꯝ",
    "punshi": "ꯄꯨꯟꯁꫫ",
    "punshee": "ꯄꯨꯟꯁꯤ",
    "meeoiba": "ꯃꯤꯑꯣꯏꯕ",
    "meeoi": "ꯃꯤꯑꯣꯏ",
    "shumang": "ꯁꯨꯃꯥꯡ",
    "leela": "ꯂꯤꯂꯥ",
    "panthoibi": "ꯄꯥꯟꯊꯣꯏꯕꫫ",
    "panthoibee": "ꯄꯥꯟꯊꯣꯏꯕꯤ",
    "oina": "ꯑꯣꯏꯅ",
    "oja": "ꯑꯣꯖꯥ",
    "kangleipak": "ꯀꯪꯂꯩꯄꯥꯛ",
    "manipur": "ꯃꯅꫫꯄꯨꯔ",
    "maneepur": "ꯃꯅꯤꯄꯨꯔ",
    "meetei": "ꯃꯤꯇꯩ",
    "meeteilon": "ꯃꯤꯇꯩꯂꯣꯟ",
    "meeteilol": "ꯃꯤꯇꯩꯂꯣꯜ",
    "meitei": "ꯃꯤꯇꯩ",
    "metei": "ꯃꯤꯇꯩ",
    "mayek": "ꯃꯌꯦꯛ",
    "puya": "ꯄꯨꯌꯥ",
    "khunung": "ꯈꯨꯅꯨꯡ",
    "khamba": "ꯈꯝꯕ",
    "thoibi": "ꯊꯣꯢꯕꫫ",
    "thoibee": "ꯊꯣꯢꯕꯤ",
    "nongda": "ꯅꯣꯡꯗ",
    "lairen": "ꯂꯥꯢꯔꯦꯟ",
    "pakhangba": "ꯄꯥꯈꯪꯕ",
    "sanahi": "ꯁꯅꯥꯍꫫ",
    "sanahee": "ꯁꯅꯥꯍꯤ",
    "sanamahe": "ꯁꯅꯥꯃꯍꫫ",
    "sanamahee": "ꯁꯅꯥꯃꯍꯤ",
    "leishemba": "ꯂꯩꯁꯦꯝꯕ",
    "ima": "ꯏꯃꯥ",
    "iba": "ꯏꯕ",
    "khurumjari": "ꯈꯨꯔꯨꯝꯖꯔꫫ",
    "khurumjaree": "ꯈꯨꯔꯨꯝꯖꯔꯤ",
    "thagatchari": "ꯊꯥꯒꯠꯆꯔꫫ",
    "thagatcharee": "ꯊꯥꯒꯠꯆꯔꯤ",
  };

  static const Map<String, String> greekTransliteration = {
    // Common Greek philosophical terms
    "Χρόνος": "ꯈ꯭ꯔꯣꯅꯣꯁ",
    "χρόνος": "ꯈ꯭ꯔꯣꯅꯣꯁ",
    "Καιρός": "ꯀꯥꯏꯔꯣꯁ",
    "καιρός": "ꯀꯥꯏꯔꯣꯁ",
    // Greek Uppercase
    'Α': 'ꯑ', 'Β': 'ꯕ', 'Γ': 'ꯒ', 'Δ': 'ꯗ', 'Ε': 'ꯑꯦ',
    'Ζ': 'ꯖ', 'Η': 'ꯑꯦ', 'Θ': 'ꯊ', 'Ι': 'ꯏ', 'Κ': 'ꯀ',
    'Λ': 'ꯂ', 'Μ': 'ꯃ', 'Ν': 'ꯅ', 'Ξ': 'ꯛꯁ', 'Ο': 'ꯑꯣ',
    'Π': 'ꯄ', 'Ρ': 'ꯔ', 'Σ': 'ꯁ', 'Τ': 'ꯇ', 'Υ': 'ꯎ',
    'Φ': 'ꯐ', 'Χ': 'ꯈ', 'Ψ': 'ꯄꯁ', 'Ω': 'ꯑꯣ',
    // Greek Lowercase
    'α': 'ꯑ', 'β': 'ꯕ', 'γ': 'ꯒ', 'δ': 'ꯗ', 'ε': 'ꯑꯦ',
    'ζ': 'ꯖ', 'η': 'ꯑꯦ', 'θ': 'ꯊ', 'ι': 'ꯏ', 'κ': 'ꯀ',
    'λ': 'ꯂ', 'μ': 'ꯃ', 'ν': 'ꯅ', 'ξ': 'ꯛꯁ', 'ο': 'ꯑꯣ',
    'π': 'ꯄ', 'ρ': 'ꯔ', 'σ': 'ꯁ', 'ς': 'ꯁ', 'τ': 'ꯇ',
    'υ': 'ꯎ', 'φ': 'ꯐ', 'χ': 'ꯈ', 'ψ': 'ꯄꯁ', 'ω': 'ꯑꯣ',
    // Greek with accents / tonos / dialytika
    'ά': 'ꯑꯥ', 'έ': 'ꯑꯦ', 'ή': 'ꯑꯦ', 'ί': 'ꯏ', 'ό': 'ꯑꯣ',
    'ύ': 'ꯎ', 'ώ': 'ꯑꯣ', 'Ά': 'ꯑꯥ', 'Έ': 'ꯑꯦ', 'Ή': 'ꯑꯦ',
    'Ί': 'ꯏ', 'Ό': 'ꯑꯣ', 'Ύ': 'ꯎ', 'Ώ': 'ꯑꯣ',
    'ϊ': 'ꯏ', 'ϋ': 'ꯎ', 'ΐ': 'ꯏ', 'ΰ': 'ꯎ',
  };

  static const List<List<String>> meeteiDigits = [
    ["0", "꯰"], ["1", "꯱"], ["2", "꯲"], ["3", "꯳"], ["4", "꯴"],
    ["5", "꯵"], ["6", "꯶"], ["7", "꯷"], ["8", "꯸"], ["9", "꯹"],
  ];

  static const Map<String, String> latinLetterFallback = {
    'a': 'ꯑ', 'b': 'ꯕ', 'c': 'ꯀ', 'd': 'ꯗ', 'e': 'ꯏ', 'f': 'ꯐ',
    'g': 'ꯒ', 'h': 'ꯍ', 'i': 'ꯏ', 'j': 'ꯖ', 'k': 'ꯀ', 'l': 'ꯂ',
    'm': 'ꯃ', 'n': 'ꯅ', 'o': 'ꯑꯣ', 'p': 'ꯄ', 'q': 'ꯀ', 'r': 'ꯔ',
    's': 'ꯁ', 't': 'ꯇ', 'u': 'ꯎ', 'v': 'ꯋ', 'w': 'ꯋ', 'x': 'ꯛꯁ',
    'y': 'ꯌ', 'z': 'ꯖ',
  };

  static String transliterateLatinWord(String token) {
    String word = token;
    for (final entry in greekTransliteration.entries) {
      word = word.replaceAll(entry.key, entry.value);
    }
    word = word.toLowerCase();

    // Manipuri phonetic typing rule: consonant + 'w' represents sou-nap (ꯧ /ou/)
    // e.g. dw -> d + sou-nap (ꯗꯧ), tw -> tou (ꯇꯧ), kmdwrige -> kamdourige -> ꯀꯃꯗꯧꯔꯤꯒꯦ
    word = word.replaceAllMapped(
      RegExp(r'([b-df-hj-np-tv-z])w(?=[b-df-hj-np-tv-z]|$|[ie])'),
      (m) => "${m[1]}ou",
    );
    word = word.replaceAllMapped(
      RegExp(r'([b-df-hj-np-tv-z])ow(?=[b-df-hj-np-tv-z]|$|[ie])'),
      (m) => "${m[1]}ou",
    );

    // Manipuri phonetic nungai/nungshi rule: nung + vowel/consonant
    word = word.replaceAllMapped(RegExp(r'nung(?=[aeiou])'), (m) => "ꯅꯨꯡꯉ");
    word = word.replaceAllMapped(RegExp(r'nung'), (m) => "ꯅꯨꯡ");

    // Manipuri phonetic khng (khang) and thng (thang) roots:
    // When followed by a vowel (-e, -i, -a), it geminates to coda ꯡ + onset ꯉ:
    // e.g. khngebo -> ꯈꯡꯉꯦꯕꯣ, khnge -> ꯈꯡꯉꯦ, khngi -> ꯈꯡꯉꯤ
    word = word.replaceAllMapped(RegExp(r'khng(?=[aeiou])'), (m) => "ꯈꯡꯉ");
    word = word.replaceAllMapped(RegExp(r'khng(?=[b-df-hj-np-tv-zꯀ-ꯢ\s]|$)'), (m) => "ꯈꯡ");
    word = word.replaceAllMapped(RegExp(r'thng(?=[aeiou])'), (m) => "ꯊꯡꯉ");
    word = word.replaceAllMapped(RegExp(r'thng(?=[b-df-hj-np-tv-zꯀ-ꯢ\s]|$)'), (m) => "ꯊꯡ");

    const clusters = [
      ["sch", "ꯁ꯭ꯀ"],
      ["tch", "ꯆ"],
      ["tion", "ꯁꯟ"],
      ["sion", "ꯁꯟ"],
      ["ight", "ꯑꯥꯏꯠ"],
      ["ous", "ꯑꯁ"],
      ["eeng", "ꯤꯡ"], // Eenap (ꯤ) + ꯡ
      ["iing", "ꫫꯡ"], // inap (ꫫ) + ꯡ
      ["yeng", "ꯌꯦꯡ"],
      ["yatng", "ꯌꯦꯡ"],
      ["yetng", "ꯌꯦꯡ"],
      ["eng", "ꯤꯡ"], // Eenap (ꯤ) + ꯡ
      ["ing", "ꫫꯡ"], // inap (ꫫ) + ꯡ
      ["all", "ꯑꯣꯜ"],
      ["ell", "ꯑꯦꯜ"],
      ["ill", "ꯏꯜ"],
      ["ull", "ꯎꯜ"],
      ["wh", "ꯋ"],
      ["ck", "ꯛ"],
      ["qu", "ꯀ꯭ꯋ"],
      ["ph", "ꯐ"],
      ["ch", "ꯆ"],
      ["sh", "ꯁ"],
      ["th", "ꯊ"],
      ["dh", "ꯙ"],
      ["gh", "ꯘ"],
      ["jh", "ꯓ"],
      ["bh", "ꯚ"],
      ["kh", "ꯈ"],
    ];

    for (final pair in clusters) {
      word = word.replaceAll(pair[0], pair[1]);
    }

    // Soft c before e, i, y -> Sam (ꯁ); hard c elsewhere -> Kok (ꯀ)
    word = word.replaceAllMapped(RegExp(r'c([eiy])'), (m) => "ꯁ${m[1]}");
    word = word.replaceAll('c', 'ꯀ');

    // Yat-nap handling after consonants or at onset:
    // e.g. kye -> k + ꯦ (ꯀꯦ), mye -> m + ꯦ (ꯃꯦ), ye -> ꯌꯦ
    word = word.replaceAllMapped(
      RegExp(r'([b-df-hj-np-tv-z]|kh|th|ph|ch|sh|dh|gh|jh|bh)(?:yat|yet|ye)'),
      (m) => "${m[1]}ꯦ",
    );
    word = word.replaceAllMapped(
      RegExp(r'(^|\s)ye(?=[b-df-hj-np-tv-zꯀ-ꯢ\s]|$)'),
      (m) => "${m[1]}ꯌꯦ",
    );
    word = word.replaceAllMapped(RegExp(r'(^|\s)ye'), (m) => "${m[1]}ꯌꯦ");

    // Coda / Syllable-final lolsum identification:
    // If ng, k, l, m, p, n (NOT followed by g), t is followed by another consonant, a Meetei character, or end-of-string
    // Convert them to their authentic lolsum form!
    word = word.replaceAllMapped(
      RegExp(r'ng(?=[b-df-hj-np-tv-zꯀ-ꯢ\s]|$)'),
      (m) => "ꯡ",
    );
    word = word.replaceAllMapped(
      RegExp(r'k(?=[b-df-hj-np-tv-zꯀ-ꯢ\s]|$)'),
      (m) => "ꯛ",
    );
    word = word.replaceAllMapped(
      RegExp(r'l(?=[b-df-hj-np-tv-zꯀ-ꯢ\s]|$)'),
      (m) => "ꯜ",
    );
    word = word.replaceAllMapped(
      RegExp(r'm(?=[b-df-hj-np-tv-zꯀ-ꯢ\s]|$)'),
      (m) => "ꯝ",
    );
    word = word.replaceAllMapped(
      RegExp(r'p(?=[b-df-hj-np-tv-zꯀ-ꯢ\s]|$)'),
      (m) => "ꯞ",
    );
    // CRITICAL: n must NOT match if followed by g (digraph 'ng')!
    word = word.replaceAllMapped(
      RegExp(r'n(?!g)(?=[b-df-hj-np-tv-zꯀ-ꯢ\s]|$)'),
      (m) => "ꯟ",
    );
    word = word.replaceAllMapped(
      RegExp(r't(?=[b-df-hj-np-tv-zꯀ-ꯢ\s]|$)'),
      (m) => "ꯠ",
    );

    // Onset ng
    word = word.replaceAll("ng", "ꯉ");

    const consonants = [
      ["k", "ꯀ"], ["s", "ꯁ"], ["l", "ꯂ"], ["m", "ꯃ"],
      ["p", "ꯄ"], ["n", "ꯅ"], ["t", "ꯇ"], ["w", "ꯋ"],
      ["y", "ꯌ"], ["h", "ꯍ"], ["g", "ꯒ"], ["r", "ꯔ"],
      ["b", "ꯕ"], ["j", "ꯖ"], ["d", "ꯗ"], ["f", "ꯐ"],
      ["v", "ꯋ"], ["z", "ꯖ"], ["x", "ꯛꯁ"], ["q", "ꯀ"],
    ];

    for (final pair in consonants) {
      word = word.replaceAll(pair[0], pair[1]);
    }

    // Initial independent vowels
    // Authentic Puya orthography: 'e' produces E-nap (ꯏ), 'ye' / 'yat' produces Yat-nap (ꯑꯦ)
    final initialVowels = [
      [RegExp(r'^yat'), 'ꯑꯦ'],
      [RegExp(r'^yet'), 'ꯑꯦ'],
      [RegExp(r'^ye'), 'ꯑꯦ'],
      [RegExp(r'^aa'), 'ꯑꯥ'],
      [RegExp(r'^ee'), 'ꯏ'],
      [RegExp(r'^ii'), 'ꯏ'],
      [RegExp(r'^ei'), 'ꯑꯩ'],
      [RegExp(r'^ai'), 'ꯑꯥꯏ'],
      [RegExp(r'^oi'), 'ꯑꯣꯏ'],
      [RegExp(r'^ui'), 'ꯎꯏ'],
      [RegExp(r'^ou'), 'ꯑꯧ'],
      [RegExp(r'^au'), 'ꯑꯧ'],
      [RegExp(r'^oo'), 'ꯎ'],
      [RegExp(r'^a'), 'ꯑ'],
      [RegExp(r'^i'), 'ꯏ'],
      [RegExp(r'^e'), 'ꯏ'],
      [RegExp(r'^u'), 'ꯎ'],
      [RegExp(r'^o'), 'ꯑꯣ'],
    ];

    for (final iv in initialVowels) {
      word = word.replaceFirst(iv[0] as RegExp, iv[1] as String);
    }

    // Dependent vowel signs (Cheitap)
    // Orthography rule: Eenap (ꯤ) is 'ee', inap (ꫫ) is 'i', Yat-nap (ꯦ) is 'ye'/'yat'
    const dependentVowels = [
      ["yat", "ꯦ"],
      ["yet", "ꯦ"],
      ["ye", "ꯦ"],
      ["aii", "ꯥꯏ"],
      ["ai", "ꯥꯏ"],
      ["aai", "ꯥꯏ"],
      ["aa", "ꯥ"],
      ["ee", "ꯤ"], // Eenap (ꯤ / 'ee')
      ["ii", "ꫫ"], // inap (ꫫ / 'ii' fallback)
      ["ei", "ꯩ"], // Chei-nap (ꯩ / Pukok 'C')
      ["oi", "ꯣꯏ"],
      ["ui", "ꯨꯏ"],
      ["ou", "ꯧ"],
      ["au", "ꯧ"],
      ["oo", "ꯨ"],
      ["a", "ꯥ"],
      ["e", "ꯤ"], // Eenap (ꯤ / 'e')
      ["i", "ꫫ"], // inap (ꫫ / 'i')
      ["u", "ꯨ"],
      ["o", "ꯣ"],
    ];

    for (final pair in dependentVowels) {
      word = word.replaceAll(pair[0], pair[1]);
    }

    // Fallback pass: eliminate remaining Latin alphabet letters
    final sb = StringBuffer();
    for (int i = 0; i < word.length; i++) {
      final ch = word[i];
      sb.write(latinLetterFallback[ch] ?? ch);
    }

    return sb.toString();
  }

  static String cleanupOrphanedVowels(String text) {
    String clean = text;
    final pattern = RegExp(r'(^|[^ꯀ-ꯢꫠ-ꫪ])([\uABE3-\uABEA\uABEC\uAAEB])');
    while (pattern.hasMatch(clean)) {
      clean = clean.replaceAllMapped(pattern, (m) => "${m[1]}ꯑ${m[2]}");
    }

    clean = clean.replaceAll('ꯑꯤ', 'ꯏ');
    clean = clean.replaceAll('ꯑꫫ', 'ꯏ');
    clean = clean.replaceAll('ꯑꯨ', 'ꯎ');
    return clean;
  }

  static String translateToMeeteiMayek(String input) {
    if (input.trim().isEmpty) return input;

    String text = input;

    final containsBengali = RegExp(r'[ঀ-৿]').hasMatch(text);
    if (containsBengali) {
      final sb = StringBuffer();
      for (int i = 0; i < text.length; i++) {
        final ch = text[i];
        sb.write(bengaliToMeeteiMap[ch] ?? ch);
      }
      return cleanupOrphanedVowels(sb.toString());
    }

    for (final entry in commonPhoneticWords.entries) {
      final regex = RegExp('\\b${entry.key}\\b', caseSensitive: false);
      text = text.replaceAll(regex, entry.value);
    }

    for (final entry in greekTransliteration.entries) {
      text = text.replaceAll(entry.key, entry.value);
    }

    final tokenRegex = RegExp(r'([a-zA-ZͰ-Ͽἀ-῿]+|[0-9]+)');
    final matches = tokenRegex.allMatches(text);
    
    final convertedParts = <String>[];
    int lastIndex = 0;

    for (final match in matches) {
      if (match.start > lastIndex) {
        String punct = text.substring(lastIndex, match.start);
        punct = punct.replaceAll('?', '꫱').replaceAll(',', '꫰').replaceAll('.', '꯫');
        convertedParts.add(punct);
      }
      final token = match.group(0)!;
      if (RegExp(r'^[a-zA-ZͰ-Ͽἀ-῿]+$').hasMatch(token)) {
        convertedParts.add(transliterateLatinWord(token));
      } else if (RegExp(r'^[0-9]+$').hasMatch(token)) {
        String d = token;
        for (final pair in meeteiDigits) {
          d = d.replaceAll(pair[0], pair[1]);
        }
        convertedParts.add(d);
      }
      lastIndex = match.end;
    }

    if (lastIndex < text.length) {
      String punct = text.substring(lastIndex);
      punct = punct.replaceAll('?', '꫱').replaceAll(',', '꫰').replaceAll('.', '꯫');
      convertedParts.add(punct);
    }

    return cleanupOrphanedVowels(convertedParts.join(''));
  }

  static String translateToMeeteiMayekWithVocab(String input) {
    if (input.isEmpty) return '';

    String text = input;

    for (final entry in extendedVocabulary.entries) {
      final regex = RegExp('\\b${entry.key}\\b', caseSensitive: false);
      text = text.replaceAll(regex, entry.value);
    }

    return translateToMeeteiMayek(text);
  }

  static String translateMarkdownToMeeteiMayek(String markdown) {
    if (markdown.isEmpty) return '';

    final lines = markdown.split('\n');
    bool inCodeBlock = false;
    final translatedLines = <String>[];

    for (final line in lines) {
      if (line.trim().startsWith('```')) {
        inCodeBlock = !inCodeBlock;
        translatedLines.add(line);
        continue;
      }

      if (inCodeBlock) {
        translatedLines.add(line);
        continue;
      }

      if (line.trim().isEmpty || line.trim() == '---' || line.trim() == '***') {
        translatedLines.add(line);
        continue;
      }

      // Headings
      final headingMatch = RegExp(r'^(#{1,6}\s+)(.*)$').firstMatch(line);
      if (headingMatch != null) {
        final hashes = headingMatch.group(1)!;
        final text = headingMatch.group(2)!;
        translatedLines.add("$hashes${_translateTextSegments(text)}");
        continue;
      }

      // Blockquote
      final quoteMatch = RegExp(r'^(\s*>\s*)(.*)$').firstMatch(line);
      if (quoteMatch != null) {
        final quotePrefix = quoteMatch.group(1)!;
        final text = quoteMatch.group(2)!;
        translatedLines.add("$quotePrefix${_translateTextSegments(text)}");
        continue;
      }

      // List items
      final listMatch = RegExp(r'^(\s*[-*+]\s+|\s*\d+\.\s+)(.*)$').firstMatch(line);
      if (listMatch != null) {
        final listPrefix = listMatch.group(1)!;
        final text = listMatch.group(2)!;
        translatedLines.add("$listPrefix${_translateTextSegments(text)}");
        continue;
      }

      // Table rows
      if (line.trim().startsWith('|') && line.trim().endsWith('|')) {
        if (RegExp(r'^\|\s*[-:]+[-|\s:]*\|$').hasMatch(line.trim())) {
          translatedLines.add(line);
          continue;
        }
        final cells = line.split('|');
        final translatedCells = cells.asMap().entries.map((e) {
          if (e.key == 0 || e.key == cells.length - 1) return e.value;
          return _translateTextSegments(e.value);
        }).toList();
        translatedLines.add(translatedCells.join('|'));
        continue;
      }

      // Paragraph text
      translatedLines.add(_translateTextSegments(line));
    }

    return translatedLines.join('\n');
  }

  static String _translateTextSegments(String text) {
    final tokenRegex = RegExp(r'(!?\[.*?\]\(.*?\)|`[^`]+`|<[^>]+>)');
    final matches = tokenRegex.allMatches(text);

    if (matches.isEmpty) {
      return translateToMeeteiMayekWithVocab(text);
    }

    final sb = StringBuffer();
    int lastIndex = 0;

    for (final match in matches) {
      if (match.start > lastIndex) {
        sb.write(translateToMeeteiMayekWithVocab(text.substring(lastIndex, match.start)));
      }
      final part = match.group(0)!;

      // Images
      final imgMatch = RegExp(r'^!\[(.*?)\]\((.*?)\)$').firstMatch(part);
      if (imgMatch != null) {
        final alt = imgMatch.group(1)!;
        final url = imgMatch.group(2)!;
        sb.write("![");
        sb.write(translateToMeeteiMayekWithVocab(alt));
        sb.write("]($url)");
      } else {
        // Links
        final linkMatch = RegExp(r'^\[(.*?)\]\((.*?)\)$').firstMatch(part);
        if (linkMatch != null) {
          final label = linkMatch.group(1)!;
          final url = linkMatch.group(2)!;
          sb.write("[");
          sb.write(translateToMeeteiMayekWithVocab(label));
          sb.write("]($url)");
        } else {
          sb.write(part);
        }
      }
      lastIndex = match.end;
    }

    if (lastIndex < text.length) {
      sb.write(translateToMeeteiMayekWithVocab(text.substring(lastIndex)));
    }

    return sb.toString();
  }

  /// 14-Level Ancient Meetei Number Hierarchy from Wakoklon Heelel Thilel Salai Ama-Ilon Pukok Puya
  /// (Documented in Meetei-lang/Pukok Key Layout_QWERTY Keyboard.pdf page 2)
  static const List<Map<String, dynamic>> pukokCountingHierarchy = [
    {"level": 1, "name": "Ama", "meitei": "ꯑꯃ", "value": "1", "zeroes": 0},
    {"level": 2, "name": "Tara", "meitei": "ꯇꯔꯥ", "value": "10", "zeroes": 1},
    {"level": 3, "name": "Chama", "meitei": "ꯆꯥꯃ", "value": "100", "zeroes": 2},
    {"level": 4, "name": "Lishing", "meitei": "ꯂꯤꯁꯤꯡ", "value": "1,000", "zeroes": 3},
    {"level": 5, "name": "Lishing Tara", "meitei": "ꯂꯤꯁꯤꯡ ꯇꯔꯥ", "value": "10,000", "zeroes": 4},
    {"level": 6, "name": "Licha", "meitei": "ꯂꯤꯆꯥ", "value": "100,000", "zeroes": 5},
    {"level": 7, "name": "Licha Tara", "meitei": "ꯂꯤꯆꯥ ꯇꯔꯥ", "value": "1,000,000", "zeroes": 6},
    {"level": 8, "name": "Lipun", "meitei": "ꯂꯤꯄꯨꯟ", "value": "10,000,000", "zeroes": 7},
    {"level": 9, "name": "Lipun Tara", "meitei": "ꯂꯤꯄꯨꯟ ꯇꯔꯥ", "value": "100,000,000", "zeroes": 8},
    {"level": 10, "name": "Lipok", "meitei": "ꯂꯤꯄꯣꯛ", "value": "1,000,000,000", "zeroes": 9},
    {"level": 11, "name": "Lipok Tara", "meitei": "ꯂꯤꯄꯣꯛ ꯇꯔꯥ", "value": "10,000,000,000", "zeroes": 10},
    {"level": 12, "name": "Likei", "meitei": "ꯂꯤꯀꯩ", "value": "100,000,000,000", "zeroes": 11},
    {"level": 13, "name": "Likei Tara", "meitei": "ꯂꯤꯀꯩ ꯇꯔꯥ", "value": "1,000,000,000,000", "zeroes": 12},
    {"level": 14, "name": "Puu Ama", "meitei": "ꯄꯨ ꯑꯃ", "value": "10,000,000,000,000", "zeroes": 13},
  ];

  /// Authentic Pukok Eeyek Keyboard Mapping (Wakoklon Puya Font)
  /// Developed by Wakambam Macha Waanglel for printing:
  /// WAKOKLON HEELEL THILEL SALAI AMA_ILON PUKOK PUYA (from Meetei-lang/Pukok Key Layout_QWERTY Keyboard.pdf)
  static const Map<String, String> unicodeToPukokKeymap = {
    // 18 Indigenous Anatomical Root Letters (Meetei Eepi-eeyek laiyek 18)
    'ꯀ': 'k', 'ꯁ': 's', 'ꯂ': 'l', 'ꯃ': 'm', 'ꯄ': 'p',
    'ꯅ': 'n', 'ꯆ': 'c', 'ꯇ': 't', 'ꯈ': 'x', 'ꯉ': 'q',
    'ꯊ': 'z', 'ꯋ': 'w', 'ꯌ': 'y', 'ꯍ': 'h', 'ꯎ': 'u',
    'ꯏ': 'e', 'ꯐ': 'f', 'ꯑ': 'a',

    // 9 Lom Consonants (Meetei lom eepe-eyek 9 letters)
    'ꯒ': 'g', // Ga (kok-lom)
    'ꯓ': 'S', // Jha (sam-lom)
    'ꯔ': 'r', // Ra (lai-lom)
    'ꯕ': 'b', // Ba (paa-lom)
    'ꯖ': 'j', // Ja (chin-lom)
    'ꯗ': 'd', // Da (tin-lom)
    'ꯘ': 'G', // Gha (khou-lom)
    'ꯙ': 'D', // Dha (thou-lom)
    'ꯚ': 'v', // Bha (Pham-lom)

    // 10 Lolsum Consonants (Meetei lolsum eeyek laiyek 10)
    'ꯛ': 'K', // Kok-lolsum
    'ꯜ': 'L', // Lai-lolsum
    'ꯝ': 'M', // Meet-lolsum
    'ꯞ': 'P', // Paa-lolsum
    'ꯟ': 'N', // Naa-lolsum
    'ꯠ': 'T', // Til-lolsum
    'ꯡ': 'Q', // Ngou-lolsum
    'ꯢ': 'E', // Ee-lolsum
    // Note: In Pukok font, 'U' is Oon-lolsum and 'A' is Atingaa-lolsum

    // 9 Cheitap-Cheinap Vowel Diacritics (from PDF 2 Page 1 & PDF 1 Page 3)
    'ꯥ': 'J', // Aa-tap
    'ꯤ': 'I', // Eenap (ee)
    'ꫫ': 'i', // inap (i)
    'ꯦ': 'Y', // Yat-nap (sounds like yet-nap)
    'ꯩ': 'C', // Chei-nap
    'ꯧ': 'O', // Shou-nap
    'ꯣ': 'o', // Ot-nap
    'ꯨ': 'F', // Uu-nap
    'ꯪ': 'H', // Nung
    '꯭': '',  // Apun / Virama (handled natively)

    // 10 Cheishing Digits (0-9)
    '꯰': '0', '꯱': '1', '꯲': '2', '꯳': '3', '꯴': '4',
    '꯵': '5', '꯶': '6', '꯷': '7', '꯸': '8', '꯹': '9',

    // 5-Khutam Arithmetic Operators & Equals
    '=': ':',  // Mannaba (colon : is equal to = in Meetei Mayek)
    '+': '/',  // Tinshinpa (+)
    '-': '\\', // Khaitokpa (-)
    '*': '-',  // Punpa (*)
    '/': '|',  // Yenthokpa (/)

    // Khutam Eeyek Shing Punctuation Signs
    '꯫': ';',  // Cheikhei / sentence terminal
    '꫰': ',',  // Cheikhan
    '꫱': ';',  // Cheishei
    ':': ':',  // Mannaba (equals/colon)
    ',': ',',  // Cheikhan
    '.': '.',  // Kheipa
    '!': '!',  // Angakpa
    '?': '?',  // Hangpa
    '(': '(',  // Sampal
    ')': ')',  // Sampal
    '꯬': '',   // Lum Iyek
    'ꫲ': '#',  // Anji (1)
    '\u25CC': '', // Dotted circle
    '\u25CB': '', // White circle
  };

  /// Converts Unicode Meetei Mayek text into ASCII character string
  /// that displays authentic Pukok Eeyek calligraphy when styled with fontFamily: 'PukokEeyek'
  static String convertUnicodeToPukokFont(String text) {
    if (text.isEmpty) return '';
    final sanitized = text.replaceAll('\u25CC', '').replaceAll('\u25CB', '');
    final sb = StringBuffer();
    for (int i = 0; i < sanitized.length; i++) {
      final ch = sanitized[i];
      sb.write(unicodeToPukokKeymap[ch] ?? ch);
    }
    // Remove any leftover orphaned combining diacritics or dotted circle artifacts
    // so the text shaper will never insert a dotted circle fallback
    return sb.toString().replaceAll(RegExp(r'[\u25CC\u25CB\uABE3-\uABEC\uAAEC-\uAAF6]'), '');
  }

  /// Inverse mapping: converts Pukok Eeyek ASCII keys back into standard Meetei Mayek Unicode
  static const Map<String, String> pukokToUnicodeMap = {
    // 18 Indigenous Anatomical Root Letters
    'k': 'ꯀ', 's': 'ꯁ', 'l': 'ꯂ', 'm': 'ꯃ', 'p': 'ꯄ',
    'n': 'ꯅ', 'c': 'ꯆ', 't': 'ꯇ', 'x': 'ꯈ', 'q': 'ꯉ',
    'z': 'ꯊ', 'w': 'ꯋ', 'y': 'ꯌ', 'h': 'ꯍ', 'u': 'ꯎ',
    'e': 'ꯏ', 'f': 'ꯐ', 'a': 'ꯑ',

    // 9 Lom Consonants
    'g': 'ꯒ', // Ga (kok-lom)
    'S': 'ꯓ', // Jha (sam-lom)
    'r': 'ꯔ', // Ra (lai-lom)
    'R': 'ꯔ', // Ra (lai-lom variant)
    'b': 'ꯕ', // Ba (paa-lom)
    'j': 'ꯖ', // Ja (chin-lom)
    'd': 'ꯗ', // Da (tin-lom)
    'G': 'ꯘ', // Gha (khou-lom)
    'D': 'ꯙ', // Dha (thou-lom)
    'v': 'ꯚ', // Bha (pham-lom)

    // 10 Lolsum Consonants
    'K': 'ꯛ', // Kok-lolsum
    'L': 'ꯜ', // Lai-lolsum
    'M': 'ꯝ', // Meet-lolsum
    'P': 'ꯞ', // Paa-lolsum
    'N': 'ꯟ', // Naa-lolsum
    'T': 'ꯠ', // Til-lolsum
    'Q': 'ꯡ', // Ngou-lolsum
    'E': 'ꯢ', // Ee-lolsum
    'U': 'ꯎ', // Oon-lolsum
    'A': 'ꯑ', // Atingaa-lolsum

    // 9 Cheitap-Cheinap Vowel Diacritics
    'J': 'ꯥ', // Aa-tap
    'i': 'ꫫ', // inap (i)
    'I': 'ꯤ', // Eenap (ee)
    'Y': 'ꯦ', // Yat-nap
    'C': 'ꯩ', // Chei-nap
    'O': 'ꯧ', // Shou-nap
    'o': 'ꯣ', // Ot-nap
    'F': 'ꯨ', // Uu-nap
    'H': 'ꯪ', // Nung

    // 10 Cheishing Digits (0-9)
    '0': '꯰', '1': '꯱', '2': '꯲', '3': '꯳', '4': '꯴',
    '5': '꯵', '6': '꯶', '7': '꯷', '8': '꯸', '9': '꯹',

    // Khutam & Punctuation Signs
    '#': 'ꫲ', // Anji
    ';': '꯫', // Cheikhei (||)
    ',': '꫰', // Cheikhan (,)
    ':': '=', // Mannaba
    '=': '=', // Mannaba
    '!': '!',
    '?': '꫱', // Cheishei
  };

  /// Converts Pukok Eeyek ASCII text (typed on QWERTY layout) into standard Unicode Meetei Mayek
  static String convertPukokToUnicode(String text) {
    if (text.isEmpty) return '';
    final sb = StringBuffer();
    for (int i = 0; i < text.length; i++) {
      final ch = text[i];
      sb.write(pukokToUnicodeMap[ch] ?? ch);
    }
    return sb.toString();
  }

  /// High-level translator: converts English/Latin into Pukok Eeyek calligraphy string
  static String translateToPukokFontWithVocab(String input) {
    final unicodeText = translateToMeeteiMayekWithVocab(input);
    return convertUnicodeToPukokFont(unicodeText);
  }

  /// Translates full Markdown text directly into authentic Pukok Eeyek calligraphy
  /// while preserving image URLs, link URLs, code blocks, and HTML tags intact.
  static String translateMarkdownToPukok(String markdown) {
    final unicodeMd = translateMarkdownToMeeteiMayek(markdown);
    return convertMarkdownToPukok(unicodeMd);
  }

  /// Converts Unicode Meetei Mayek Markdown into Pukok Eeyek ASCII key sequences
  /// without corrupting image URLs or link paths.
  static String convertMarkdownToPukok(String markdown) {
    if (markdown.isEmpty) return '';

    final lines = markdown.split('\n');
    bool inCodeBlock = false;
    final convertedLines = <String>[];

    for (final line in lines) {
      if (line.trim().startsWith('```')) {
        inCodeBlock = !inCodeBlock;
        convertedLines.add(line);
        continue;
      }

      if (inCodeBlock) {
        convertedLines.add(line);
        continue;
      }

      if (line.trim().isEmpty || line.trim() == '---' || line.trim() == '***') {
        convertedLines.add(line);
        continue;
      }

      // Headings
      final headingMatch = RegExp(r'^(#{1,6}\s+)(.*)$').firstMatch(line);
      if (headingMatch != null) {
        final hashes = headingMatch.group(1)!;
        final text = headingMatch.group(2)!;
        convertedLines.add("$hashes${_convertMarkdownTextSegmentsToPukok(text)}");
        continue;
      }

      // Blockquote
      final quoteMatch = RegExp(r'^(\s*>\s*)(.*)$').firstMatch(line);
      if (quoteMatch != null) {
        final quotePrefix = quoteMatch.group(1)!;
        final text = quoteMatch.group(2)!;
        convertedLines.add("$quotePrefix${_convertMarkdownTextSegmentsToPukok(text)}");
        continue;
      }

      // List items
      final listMatch = RegExp(r'^(\s*[-*+]\s+|\s*\d+\.\s+)(.*)$').firstMatch(line);
      if (listMatch != null) {
        final listPrefix = listMatch.group(1)!;
        final text = listMatch.group(2)!;
        convertedLines.add("$listPrefix${_convertMarkdownTextSegmentsToPukok(text)}");
        continue;
      }

      // Table rows
      if (line.trim().startsWith('|') && line.trim().endsWith('|')) {
        if (RegExp(r'^\|\s*[-:]+[-|\s:]*\|$').hasMatch(line.trim())) {
          convertedLines.add(line);
          continue;
        }
        final cells = line.split('|');
        final convertedCells = cells.asMap().entries.map((e) {
          if (e.key == 0 || e.key == cells.length - 1) return e.value;
          return _convertMarkdownTextSegmentsToPukok(e.value);
        }).toList();
        convertedLines.add(convertedCells.join('|'));
        continue;
      }

      // Paragraph text
      convertedLines.add(_convertMarkdownTextSegmentsToPukok(line));
    }

    return convertedLines.join('\n');
  }

  static String _convertMarkdownTextSegmentsToPukok(String text) {
    final tokenRegex = RegExp(r'(!?\[.*?\]\(.*?\)|`[^`]+`|<[^>]+>)');
    final matches = tokenRegex.allMatches(text);

    if (matches.isEmpty) {
      return convertUnicodeToPukokFont(text);
    }

    final sb = StringBuffer();
    int lastIndex = 0;

    for (final match in matches) {
      if (match.start > lastIndex) {
        sb.write(convertUnicodeToPukokFont(text.substring(lastIndex, match.start)));
      }
      final part = match.group(0)!;

      // Images: ![alt](url) -> only convert alt, keep url intact!
      final imgMatch = RegExp(r'^!\[(.*?)\]\((.*?)\)$').firstMatch(part);
      if (imgMatch != null) {
        final alt = imgMatch.group(1)!;
        final url = imgMatch.group(2)!;
        sb.write("![");
        sb.write(convertUnicodeToPukokFont(alt));
        sb.write("]($url)");
      } else {
        // Links: [label](url) -> only convert label, keep url intact!
        final linkMatch = RegExp(r'^\[(.*?)\]\((.*?)\)$').firstMatch(part);
        if (linkMatch != null) {
          final label = linkMatch.group(1)!;
          final url = linkMatch.group(2)!;
          sb.write("[");
          sb.write(convertUnicodeToPukokFont(label));
          sb.write("]($url)");
        } else {
          sb.write(part);
        }
      }
      lastIndex = match.end;
    }

    if (lastIndex < text.length) {
      sb.write(convertUnicodeToPukokFont(text.substring(lastIndex)));
    }

    return sb.toString();
  }
}

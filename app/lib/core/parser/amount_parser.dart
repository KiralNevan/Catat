import 'dart:math' as math;

class ParsedAmount {
  const ParsedAmount({
    required this.value,
    required this.start,
    required this.end,
    required this.raw,
  });

  final int value;
  final int start;
  final int end;
  final String raw;

  @override
  String toString() => 'ParsedAmount($value, "$raw")';
}

class _Candidate {
  const _Candidate(this.value, this.start, this.end, this.raw);

  final int value;
  final int start;
  final int end;
  final String raw;
}

const _slangValues = <String, int>{
  'goceng': 5000,
  'ceban': 10000,
  'gopek': 500,
  'seceng': 1000,
  'cepek': 100,
};

const _digitWords = <String, int>{
  'nol': 0,
  'satu': 1,
  'dua': 2,
  'tiga': 3,
  'empat': 4,
  'lima': 5,
  'enam': 6,
  'tujuh': 7,
  'delapan': 8,
  'sembilan': 9,
};

final _numberWords = <String>{
  ..._digitWords.keys,
  'sepuluh',
  'sebelas',
  'belas',
  'puluh',
  'ratus',
  'seratus',
  'seribu',
  'sejuta',
  'ribu',
  'juta',
};

final _rpPattern = RegExp(
  r'(?<![\w])rp\.?\s*([0-9][0-9.]*)',
  caseSensitive: false,
);
final _unitPattern = RegExp(
  r'(?<![\d.])(\d+(?:[.,]\d+)?)\s*(rb|ribu|k|jt|juta)\b',
  caseSensitive: false,
);
final _groupedPattern = RegExp(r'(?<![\d.])(\d{1,3}(?:\.\d{3})+)(?![\d.])');
final _plainPattern = RegExp(r'(?<![\d.])(\d{4,})(?![\d.])');
final _slangPattern = RegExp(
  r'(?<![\w])(goceng|ceban|gopek|seceng|cepek)(?![\w])',
  caseSensitive: false,
);
final _wordPattern = RegExp(r'[a-zA-Z]+');

List<ParsedAmount> extractAmounts(String text) {
  final candidates = <_Candidate>[];

  for (final match in _rpPattern.allMatches(text)) {
    final raw = match.group(1)!;
    final value = int.tryParse(raw.replaceAll('.', '').replaceAll(',', ''));
    if (value != null) {
      candidates.add(
        _Candidate(value, match.start, match.end, match.group(0)!),
      );
    }
  }

  for (final match in _unitPattern.allMatches(text)) {
    final value = _parseUnitNumber(match.group(1)!, match.group(2)!);
    if (value != null) {
      candidates.add(
        _Candidate(value, match.start, match.end, match.group(0)!),
      );
    }
  }

  for (final match in _groupedPattern.allMatches(text)) {
    final value = int.tryParse(match.group(1)!.replaceAll('.', ''));
    if (value != null) {
      candidates.add(
        _Candidate(value, match.start, match.end, match.group(0)!),
      );
    }
  }

  for (final match in _plainPattern.allMatches(text)) {
    final value = int.tryParse(match.group(1)!);
    if (value != null) {
      candidates.add(
        _Candidate(value, match.start, match.end, match.group(0)!),
      );
    }
  }

  for (final match in _slangPattern.allMatches(text)) {
    final value = _slangValues[match.group(1)!.toLowerCase()];
    if (value != null) {
      candidates.add(
        _Candidate(value, match.start, match.end, match.group(0)!),
      );
    }
  }

  candidates.addAll(_numberWordCandidates(text));

  candidates.sort((a, b) => a.start.compareTo(b.start));

  final accepted = <ParsedAmount>[];
  var lastEnd = -1;
  for (final candidate in candidates) {
    if (candidate.start < lastEnd) continue;
    if (candidate.value <= 0 || candidate.value >= 100000000000) continue;
    if (_isNegativeAt(text, candidate.start)) continue;
    accepted.add(
      ParsedAmount(
        value: candidate.value,
        start: candidate.start,
        end: candidate.end,
        raw: candidate.raw,
      ),
    );
    lastEnd = candidate.end;
  }

  return accepted;
}

bool _isNegativeAt(String text, int start) {
  var index = start - 1;
  while (index >= 0 && text[index] == ' ') {
    index--;
  }
  return index >= 0 && text[index] == '-';
}

int? _parseUnitNumber(String raw, String unit) {
  final multiplier = switch (unit.toLowerCase()) {
    'rb' || 'ribu' || 'k' => 1000,
    'jt' || 'juta' => 1000000,
    _ => null,
  };
  if (multiplier == null) return null;

  double number;
  final separatorIndex = raw.indexOf(RegExp(r'[.,]'));
  if (separatorIndex >= 0) {
    final fraction = raw.substring(separatorIndex + 1);
    if (fraction.length == 3 &&
        !raw.substring(0, separatorIndex).contains(RegExp(r'[.,]'))) {
      // "1.500rb" dibaca sebagai 1500 ribu, bukan 1,5 ribu.
      number = double.parse(raw.replaceAll('.', '').replaceAll(',', ''));
    } else {
      number = double.parse(raw.replaceAll(',', '.'));
    }
  } else {
    number = double.parse(raw);
  }

  return (number * multiplier).round();
}

Iterable<_Candidate> _numberWordCandidates(String text) sync* {
  final tokens = _wordPattern
      .allMatches(text)
      .map((m) => (word: m.group(0)!.toLowerCase(), start: m.start, end: m.end))
      .toList();

  var index = 0;
  while (index < tokens.length) {
    final token = tokens[index];
    if (!_numberWords.contains(token.word)) {
      index++;
      continue;
    }

    var endIndex = index;
    while (endIndex < tokens.length &&
        _numberWords.contains(tokens[endIndex].word)) {
      endIndex++;
    }

    final words = tokens
        .sublist(index, endIndex)
        .map((token) => token.word)
        .toList();
    final value = _parseNumberWords(words);
    if (value > 0) {
      yield _Candidate(
        value,
        tokens[index].start,
        tokens[endIndex - 1].end,
        text.substring(tokens[index].start, tokens[endIndex - 1].end),
      );
    }
    index = math.max(endIndex, index + 1);
  }
}

int _parseNumberWords(List<String> words) {
  var total = 0;
  var current = 0;
  var last = 0;

  for (final word in words) {
    final digit = _digitWords[word];
    if (digit != null) {
      current += digit;
      last = digit;
      continue;
    }

    switch (word) {
      case 'sepuluh':
        current += 10;
        last = 10;
      case 'sebelas':
        current += 11;
        last = 11;
      case 'belas':
        current += 10;
        last += 10;
      case 'puluh':
        final base = last == 0 ? 1 : last;
        current = current - last + base * 10;
        last = base * 10;
      case 'ratus':
        final base = last == 0 ? 1 : last;
        current = current - last + base * 100;
        last = base * 100;
      case 'seratus':
        current += 100;
        last = 100;
      case 'seribu':
        total += (current == 0 ? 1 : current) * 1000;
        current = 0;
        last = 0;
      case 'sejuta':
        total += (current == 0 ? 1 : current) * 1000000;
        current = 0;
        last = 0;
      case 'ribu':
        total += (current == 0 ? 1 : current) * 1000;
        current = 0;
        last = 0;
      case 'juta':
        total += (current == 0 ? 1 : current) * 1000000;
        current = 0;
        last = 0;
    }
  }

  return total + current;
}

/// Membersihkan nominal dari catatan agar judul transaksi tidak menampilkan
/// angka lagi, mis. "kopi 30rb" menjadi "kopi".
String noteFromText(String text) {
  final amounts = extractAmounts(text);
  var cleaned = text;
  if (amounts.isNotEmpty) {
    final buffer = StringBuffer();
    var cursor = 0;
    for (final amount in amounts) {
      buffer.write(text.substring(cursor, amount.start));
      cursor = amount.end;
    }
    buffer.write(text.substring(cursor));
    cleaned = buffer.toString();
  }
  final tidied = cleaned
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceAll(RegExp(r'^[\s,.;:+\-&]+|[\s,.;:+\-&]+$'), '')
      .trim();
  return _trimTrailingFillers(tidied);
}

const _trailingFillers = <String>[
  'untuk',
  'buat',
  'dengan',
  'pakai',
  'pake',
  'by',
  'via',
  'dari',
  'di',
  'ke',
  'sebesar',
  'senilai',
  'seharga',
];

String _trimTrailingFillers(String text) {
  var result = text;
  var changed = true;
  while (changed) {
    changed = false;
    final lower = result.toLowerCase();
    for (final filler in _trailingFillers) {
      if (lower == filler || lower.endsWith(' $filler')) {
        result = result.substring(0, result.length - filler.length).trim();
        changed = true;
        break;
      }
    }
  }
  return result;
}

List<String> splitCaptureSegments(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return const [];

  final amounts = extractAmounts(trimmed);
  if (amounts.length <= 1) return [trimmed];

  final byDelimiter = trimmed
      .split(
        RegExp(
          r'\s*(?:,|\+|&|\bdan\b|\bterus\b|\blalu\b)\s*',
          caseSensitive: false,
        ),
      )
      .map((part) => part.trim())
      .where((part) => part.isNotEmpty)
      .toList();

  if (byDelimiter.length == amounts.length) {
    return byDelimiter.take(10).toList();
  }

  final segments = <String>[];
  var start = 0;
  for (final amount in amounts) {
    final end = amount.end;
    final segment = trimmed.substring(start, end).trim();
    if (segment.isNotEmpty) segments.add(segment);
    start = end;
  }
  if (start < trimmed.length) {
    final rest = trimmed.substring(start).trim();
    if (rest.isNotEmpty) {
      if (segments.isEmpty) {
        segments.add(rest);
      } else {
        segments[segments.length - 1] = '${segments.last} $rest';
      }
    }
  }

  return segments.take(10).toList();
}

import 'dart:convert';

import 'package:kelola/domain/containers/container_images.dart';

class ContainerImagesParser {
  const ContainerImagesParser();

  ContainerImageInventory parse(String stdout, {String engine = 'docker'}) {
    final imageBody = _section(stdout, 'IMAGES');
    final dfBody = _section(stdout, 'DF');
    final images = _parseImages(imageBody, engine)
      ..sort((a, b) => b.sizeBytes.compareTo(a.sizeBytes));
    final prunable = engine == 'podman'
        ? _podmanPrunable(imageBody)
        : _dockerPrunable(dfBody);
    final bytes = _sum(prunable);
    return ContainerImageInventory(
      images: images,
      prunableCount: prunable?.length,
      reclaimableBytes: bytes ?? 0,
      reclaimableLabel: bytes == null ? '' : _labelFromBytes(bytes),
      engine: engine,
    );
  }

  List<ContainerImage> _parseImages(String body, String engine) {
    final trimmed = body.trim();
    if (trimmed.isEmpty) {
      return [];
    }
    if (trimmed.startsWith('[')) {
      return _parsePodmanArray(trimmed);
    }
    final out = <ContainerImage>[];
    for (final line in trimmed.split('\n')) {
      final t = line.trim();
      if (!t.startsWith('{')) {
        continue;
      }
      try {
        final decoded = jsonDecode(t);
        if (decoded is Map) {
          final img = _fromMap(decoded.cast<String, dynamic>(), engine);
          if (img != null) {
            out.add(img);
          }
        }
      } on FormatException {
        continue;
      }
    }
    return out;
  }

  List<ContainerImage> _parsePodmanArray(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return [];
      }
      final out = <ContainerImage>[];
      for (final item in decoded) {
        if (item is! Map) {
          continue;
        }
        final img = _fromMap(item.cast<String, dynamic>(), 'podman');
        if (img != null) {
          out.add(img);
        }
      }
      return out;
    } on FormatException {
      return [];
    }
  }

  ContainerImage? _fromMap(Map<String, dynamic> map, String engine) {
    final id = (map['ID'] ?? map['Id'] ?? '').toString();
    if (id.isEmpty) {
      return null;
    }
    var repository = (map['Repository'] ?? map['Names'] ?? '').toString();
    final names = map['Names'];
    if (names is List && names.isNotEmpty) {
      repository = names.first.toString();
    }
    final tag = (map['Tag'] ?? '').toString();
    final sizeRaw = map['Size'] ?? map['VirtualSize'] ?? '';
    final sizeLabel = sizeRaw is num ? _labelFromBytes(sizeRaw.toInt()) : sizeRaw.toString();
    final sizeBytes = sizeRaw is num
        ? sizeRaw.toInt()
        : parseByteSize(sizeRaw.toString());
    return ContainerImage(
      id: id,
      repository: repository,
      tag: tag,
      sizeLabel: sizeLabel,
      sizeBytes: sizeBytes,
    );
  }

  /// Bytes only this image holds, per prunable image. An unreadable size is
  /// null. The whole result is null when the engine gave no list.
  List<int?>? _dockerPrunable(String df) {
    final images = _decodeList(df);
    if (images == null) {
      return null;
    }
    return [
      for (final img in images)
        // An image pulled by digest has no tag but keeps its repository, and
        // prune leaves it alone.
        if (img['Repository'] == '<none>' &&
            img['Tag'] == '<none>' &&
            '${img['Containers']}' == '0')
          _sizeOrNull('${img['UniqueSize']}'),
    ];
  }

  List<int?>? _podmanPrunable(String raw) {
    final images = _decodeList(raw);
    if (images == null) {
      return null;
    }
    return [
      for (final img in images)
        if (img['Dangling'] == true && (img['Containers'] ?? 0) == 0)
          switch ((img['Size'], img['SharedSize'] ?? 0)) {
            (final num size, final num shared) => (size - shared).toInt(),
            _ => null,
          },
    ];
  }

  List<Map<String, dynamic>>? _decodeList(String raw) {
    try {
      final decoded = jsonDecode(raw.trim());
      if (decoded is! List) {
        return null;
      }
      return [
        for (final item in decoded)
          if (item is Map) item.cast<String, dynamic>(),
      ];
    } on FormatException {
      return null;
    }
  }

  int? _sizeOrNull(String raw) {
    return RegExp(r'^[\d.]+\s*([KMGT]i?)?B$', caseSensitive: false)
            .hasMatch(raw.trim())
        ? parseByteSize(raw)
        : null;
  }

  int? _sum(List<int?>? sizes) {
    if (sizes == null || sizes.contains(null)) {
      return null;
    }
    return sizes.fold<int>(0, (sum, s) => sum + s!);
  }

  String _labelFromBytes(int bytes) {
    if (bytes >= 1000000000) {
      return '${(bytes / 1000000000).toStringAsFixed(1)}GB';
    }
    if (bytes >= 1000000) {
      return '${(bytes / 1000000).toStringAsFixed(1)}MB';
    }
    if (bytes >= 1000) {
      return '${(bytes / 1000).toStringAsFixed(1)}kB';
    }
    return '${bytes}B';
  }

  String _section(String stdout, String name) {
    final marker = '---$name---';
    final i = stdout.indexOf(marker);
    if (i < 0) {
      return stdout.trim();
    }
    final start = i + marker.length;
    final next = RegExp(r'^---[A-Z_]+---\s*$', multiLine: true)
        .firstMatch(stdout.substring(start));
    final end = next == null ? stdout.length : start + next.start;
    return stdout.substring(start, end).replaceAll('\r', '').trim();
  }
}

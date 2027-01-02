/// One OPDS catalog source the user can browse.
class CatalogSource {
  const CatalogSource({
    required this.id,
    required this.name,
    required this.url,
    this.description = '',
    this.builtIn = false,
  });

  final String id;
  final String name;
  final String url;
  final String description;
  final bool builtIn;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'url': url,
      'description': description,
      'builtIn': builtIn,
    };
  }

  static CatalogSource? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final String id = (raw['id'] as String? ?? '').trim();
    final String name = (raw['name'] as String? ?? '').trim();
    final String url = (raw['url'] as String? ?? '').trim();
    if (id.isEmpty || name.isEmpty || url.isEmpty) return null;
    return CatalogSource(
      id: id,
      name: name,
      url: url,
      description: raw['description'] as String? ?? '',
      builtIn: raw['builtIn'] == true,
    );
  }
}

/// Public-domain catalogs that work without an account.
const List<CatalogSource> defaultCatalogSources = <CatalogSource>[
  CatalogSource(
    id: 'gutenberg',
    name: 'Project Gutenberg',
    url: 'https://www.gutenberg.org/ebooks.opds/',
    description: 'Public-domain ebooks in EPUB, TXT and other formats.',
    builtIn: true,
  ),
  CatalogSource(
    id: 'standardebooks',
    name: 'Standard Ebooks',
    url: 'https://standardebooks.org/opds',
    description: 'Carefully edited public-domain ebooks.',
    builtIn: true,
  ),
];

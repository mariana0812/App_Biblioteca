/// Datos de la compra de un ejemplar (tienda, factura, fecha, precio).
class Purchase {
  const Purchase({this.store, this.invoiceNumber, this.date, this.price});

  final String? store;
  final String? invoiceNumber;
  final DateTime? date;

  /// Precio pagado por ejemplar.
  final double? price;

  bool get isEmpty =>
      (store == null || store!.isEmpty) &&
      (invoiceNumber == null || invoiceNumber!.isEmpty) &&
      date == null &&
      price == null;

  Map<String, dynamic> toJson() => {
        if (store != null) 'store': store,
        if (invoiceNumber != null) 'invoiceNumber': invoiceNumber,
        if (date != null) 'date': date!.toIso8601String(),
        if (price != null) 'price': price,
      };

  factory Purchase.fromJson(Map<String, dynamic> j) => Purchase(
        store: j['store'] as String?,
        invoiceNumber: j['invoiceNumber'] as String?,
        date: j['date'] == null ? null : DateTime.tryParse(j['date'] as String),
        price: (j['price'] as num?)?.toDouble(),
      );
}

/// En qué va la lectura del libro. `wishlist` = todavía no lo tienes.
enum ReadingStatus {
  pending('Pendiente'),
  reading('Leyendo'),
  read('Leído'),
  wishlist('Lista de deseos');

  const ReadingStatus(this.label);
  final String label;

  static ReadingStatus parse(String? name) => values.firstWhere(
        (v) => v.name == name,
        orElse: () => ReadingStatus.pending,
      );
}

/// Un libro de la biblioteca. Si `id` está vacío es un borrador que aún
/// no se ha guardado.
class Book {
  const Book({
    required this.id,
    required this.title,
    this.authors = const [],
    this.isbn13,
    this.isbn10,
    this.publisher,
    this.publishedDate,
    this.pageCount,
    this.description,
    this.coverUrl,
    this.language,
    this.collection = defaultCollection,
    this.tags = const [],
    this.copies = 1,
    required this.addedAt,
    DateTime? updatedAt,
    this.bookmarked = false,
    this.purchase,
    this.notes,
    this.status = ReadingStatus.pending,
    this.progress = 0,
    this.finishedAt,
  }) : updatedAt = updatedAt ?? addedAt;

  static const defaultCollection = 'Varios';

  factory Book.blank() => Book(id: '', title: '', addedAt: DateTime.now());

  final String id;
  final String title;
  final List<String> authors;
  final String? isbn13;
  final String? isbn10;
  final String? publisher;

  /// Como viene de la API: "2011", "2011-05" o "2011-05-03".
  final String? publishedDate;
  final int? pageCount;
  final String? description;
  final String? coverUrl;
  final String? language;
  final String collection;
  final List<String> tags;
  final int copies;
  final DateTime addedAt;

  /// Último cambio; decide qué versión gana al sincronizar.
  final DateTime updatedAt;
  final bool bookmarked;
  final Purchase? purchase;
  final String? notes;
  final ReadingStatus status;

  /// Porcentaje leído (0–100), útil mientras está en "Leyendo".
  final int progress;

  /// Cuándo lo terminaste de leer.
  final DateTime? finishedAt;

  /// Calificación de 1 a 5 estrellas (null = sin calificar).
  final int? rating;

  bool get owned => status != ReadingStatus.wishlist;

  /// "Leyendo · 34%", "Pendiente"…
  String get statusLabel => status == ReadingStatus.reading && progress > 0
      ? '${status.label} · $progress%'
      : status.label;

  String get authorsLabel => authors.join(', ');

  String? get year => publishedDate == null
      ? null
      : RegExp(r'\d{4}').firstMatch(publishedDate!)?.group(0);

  Book copyWith({
    String? id,
    String? title,
    List<String>? authors,
    String? isbn13,
    String? isbn10,
    String? publisher,
    String? publishedDate,
    int? pageCount,
    String? description,
    String? coverUrl,
    String? language,
    String? collection,
    List<String>? tags,
    int? copies,
    DateTime? addedAt,
    DateTime? updatedAt,
    bool? bookmarked,
    Purchase? purchase,
    String? notes,
    ReadingStatus? status,
    int? progress,
    DateTime? finishedAt,
    int? rating,
  }) =>
      Book(
        id: id ?? this.id,
        title: title ?? this.title,
        authors: authors ?? this.authors,
        isbn13: isbn13 ?? this.isbn13,
        isbn10: isbn10 ?? this.isbn10,
        publisher: publisher ?? this.publisher,
        publishedDate: publishedDate ?? this.publishedDate,
        pageCount: pageCount ?? this.pageCount,
        description: description ?? this.description,
        coverUrl: coverUrl ?? this.coverUrl,
        language: language ?? this.language,
        collection: collection ?? this.collection,
        tags: tags ?? this.tags,
        copies: copies ?? this.copies,
        addedAt: addedAt ?? this.addedAt,
        updatedAt: updatedAt ?? this.updatedAt,
        bookmarked: bookmarked ?? this.bookmarked,
        purchase: purchase ?? this.purchase,
        notes: notes ?? this.notes,
        status: status ?? this.status,
        progress: progress ?? this.progress,
        finishedAt: finishedAt ?? this.finishedAt,
        rating: rating ?? this.rating,
      );

  /// Pone (1–5) o quita (null) la calificación.
  Book withRating(int? stars) => Book(
        id: id,
        title: title,
        authors: authors,
        isbn13: isbn13,
        isbn10: isbn10,
        publisher: publisher,
        publishedDate: publishedDate,
        pageCount: pageCount,
        description: description,
        coverUrl: coverUrl,
        language: language,
        collection: collection,
        tags: tags,
        copies: copies,
        addedAt: addedAt,
        updatedAt: updatedAt,
        bookmarked: bookmarked,
        purchase: purchase,
        notes: notes,
        status: status,
        progress: progress,
        finishedAt: finishedAt,
        rating: stars == null ? null : stars.clamp(1, 5),
      );

  /// Cambia el estado de lectura y guarda cuándo se terminó.
  Book withStatus(ReadingStatus newStatus, {int? progress}) => copyWith(
        status: newStatus,
        progress: newStatus == ReadingStatus.read
            ? 100
            : (progress ?? (newStatus == ReadingStatus.reading ? this.progress : 0)),
        finishedAt: newStatus == ReadingStatus.read && status != ReadingStatus.read
            ? DateTime.now()
            : null,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'authors': authors,
        if (isbn13 != null) 'isbn13': isbn13,
        if (isbn10 != null) 'isbn10': isbn10,
        if (publisher != null) 'publisher': publisher,
        if (publishedDate != null) 'publishedDate': publishedDate,
        if (pageCount != null) 'pageCount': pageCount,
        if (description != null) 'description': description,
        if (coverUrl != null) 'coverUrl': coverUrl,
        if (language != null) 'language': language,
        'collection': collection,
        'tags': tags,
        'copies': copies,
        'addedAt': addedAt.toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
        'bookmarked': bookmarked,
        if (purchase != null && !purchase!.isEmpty)
          'purchase': purchase!.toJson(),
        if (notes != null) 'notes': notes,
        'status': status.name,
        if (progress > 0) 'progress': progress,
        if (finishedAt != null) 'finishedAt': finishedAt!.toIso8601String(),
        if (rating != null) 'rating': rating,
      };

  factory Book.fromJson(Map<String, dynamic> j) => Book(
        id: j['id'] as String,
        title: (j['title'] as String?) ?? '',
        authors: _stringList(j['authors']),
        isbn13: j['isbn13'] as String?,
        isbn10: j['isbn10'] as String?,
        publisher: j['publisher'] as String?,
        publishedDate: j['publishedDate'] as String?,
        pageCount: (j['pageCount'] as num?)?.toInt(),
        description: j['description'] as String?,
        coverUrl: j['coverUrl'] as String?,
        language: j['language'] as String?,
        collection: (j['collection'] as String?) ?? defaultCollection,
        tags: _stringList(j['tags']),
        copies: (j['copies'] as num?)?.toInt() ?? 1,
        addedAt: DateTime.tryParse((j['addedAt'] as String?) ?? '') ??
            DateTime.now(),
        updatedAt: DateTime.tryParse((j['updatedAt'] as String?) ?? ''),
        bookmarked: (j['bookmarked'] as bool?) ?? false,
        purchase: j['purchase'] == null
            ? null
            : Purchase.fromJson(
                Map<String, dynamic>.from(j['purchase'] as Map)),
        notes: j['notes'] as String?,
        status: ReadingStatus.parse(j['status'] as String?),
        progress: ((j['progress'] as num?)?.toInt() ?? 0).clamp(0, 100),
        finishedAt: DateTime.tryParse((j['finishedAt'] as String?) ?? ''),
        rating: (j['rating'] as num?)?.toInt().clamp(1, 5),
      );

  static List<String> _stringList(Object? value) =>
      (value as List?)?.map((e) => e.toString()).toList() ?? const [];
}

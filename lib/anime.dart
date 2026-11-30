class Anime {
  final String id;
  final String name;
  final String desc;
  final String image;
  final String rating;
  final int? episodeCount;

  const Anime({
    required this.id,
    required this.name,
    required this.desc,
    required this.image,
    required this.rating,
    this.episodeCount,
  });

  factory Anime.fromJson(Map<String, dynamic> json) {
    final attributes = json['attributes'];

    final safeAttributes =
        attributes is Map<String, dynamic>
            ? attributes
            : <String, dynamic>{};

    // Get poster image data
    final poster = safeAttributes['posterImage'];
    final cover = safeAttributes['coverImage'];

    print('ANIME: ${safeAttributes['canonicalTitle']}');
    print('POSTER IMAGE: $poster');
    print('COVER IMAGE: $cover');

    // Convert image data into a safe Map
    Map<String, dynamic> safeImage(dynamic value) {
      if (value is Map<String, dynamic>) {
        return value;
      }

      return {};
    }

    // Get the first available image URL
    String getImageUrl(dynamic imageData) {
      final images = safeImage(imageData);

      final sizes = [
        'medium',
        'large',
        'small',
        'original',
        'tiny',
      ];

      for (final size in sizes) {
        final value = images[size];

        if (value is String && value.trim().isNotEmpty) {
          return value;
        }
      }

      return '';
    }

    // Try posterImage first, then coverImage
    String imageUrl = getImageUrl(poster);

    if (imageUrl.isEmpty) {
      imageUrl = getImageUrl(cover);
    }

    print('FINAL IMAGE URL: $imageUrl');

    // Get anime title
    final rawTitle = safeAttributes['canonicalTitle'];

    final title =
        rawTitle is String && rawTitle.trim().isNotEmpty
            ? rawTitle
            : 'Untitled anime';

    // Get description
    final rawDescription = safeAttributes['description'];

    final description =
        rawDescription is String && rawDescription.trim().isNotEmpty
            ? rawDescription
            : 'No description available';

    // Get rating
    final rawRating = safeAttributes['averageRating'];

    final rating =
        rawRating != null ? rawRating.toString() : 'N/A';

    // Get episode count
    final rawEpisodes = safeAttributes['episodeCount'];

    final int? episodes =
        rawEpisodes is num ? rawEpisodes.toInt() : null;

    return Anime(
      id: json['id']?.toString() ?? '',
      name: title,
      desc: description,
      image: imageUrl,
      rating: rating,
      episodeCount: episodes,
    );
  }
}
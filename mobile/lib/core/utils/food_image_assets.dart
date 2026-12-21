import '../../features/ingredients/domain/ingredient_image_assets.dart';

/// Resolves food & ingredient titles, slugs, or backend static URLs directly
/// to bundled `mobile/assets/images/` images so every food card displays an
/// instant, crisp local photograph offline and online.
abstract final class FoodImageAssets {
  static String? _safe(String? path) => path;
  static const Map<String, String> _dishBySlug = {
    'choyxona-palov': 'assets/images/dishes/choyxona-palov.jpg',
    'tovuq-palov-yengil': 'assets/images/dishes/tovuq-palov-yengil.jpg',
    'samarqand-zigir-osh': 'assets/images/dishes/samarqand-zigir-osh.jpg',
    'goshtli-manti': 'assets/images/dishes/goshtli-manti.jpg',
    'qovoqli-manti': 'assets/images/dishes/qovoqli-manti.jpg',
    'dimlama': 'assets/images/dishes/dimlama.jpg',
    'qozon-kabob': 'assets/images/dishes/qozon-kabob.jpg',
    'tovuq-shashlik': 'assets/images/dishes/tovuq-shashlik.jpg',
    'mol-goshtli-shashlik': 'assets/images/dishes/mol-goshtli-shashlik.jpg',
    'qiyma-shashlik': 'assets/images/dishes/qiyma-shashlik.jpg',
    'norin': 'assets/images/dishes/norin.jpg',
    'xonim': 'assets/images/dishes/xonim.jpg',
    'qaynatma-chuchvara': 'assets/images/dishes/qaynatma-chuchvara.jpg',
    'tuxum-barak-xorazm': 'assets/images/dishes/tuxum-barak-xorazm.jpg',
    'shivit-oshi-xorazm': 'assets/images/dishes/shivit-oshi-xorazm.jpg',
    'gumma-xorazm': 'assets/images/dishes/gumma-xorazm.jpg',
    'ijjan-xorazm': 'assets/images/dishes/ijjan-xorazm.jpg',
    'beshbarmoq': 'assets/images/dishes/beshbarmoq.jpg',
    'tok-dolma': 'assets/images/dishes/tok-dolma.jpg',
    'qovurilgan-amudaryo-baliq':
        'assets/images/dishes/qovurilgan-amudaryo-baliq.jpg',
    'grechka-tovuq-kokrak': 'assets/images/dishes/grechka-tovuq-kokrak.jpg',
    'guruch-bugda-kotlet': 'assets/images/dishes/guruch-bugda-kotlet.jpg',
    'qoy-goshtli-shorva': 'assets/images/dishes/qoy-goshtli-shorva.jpg',
    'tovuq-shorva': 'assets/images/dishes/tovuq-shorva.jpg',
    'mastava': 'assets/images/dishes/mastava.jpg',
    'moshxorda': 'assets/images/dishes/moshxorda.jpg',
    'suyuq-lagmon': 'assets/images/dishes/suyuq-lagmon.jpg',
    'qovurma-lagmon': 'assets/images/dishes/qovurma-lagmon.jpg',
    'ugra-osh': 'assets/images/dishes/ugra-osh.jpg',
    'chuchvara-shorva': 'assets/images/dishes/chuchvara-shorva.jpg',
    'koza-shorva': 'assets/images/dishes/koza-shorva.jpg',
    'achichuk': 'assets/images/dishes/achichuk.jpg',
    'baqlajonli-salat': 'assets/images/dishes/baqlajonli-salat.jpg',
    'sabzili-salat-yogsiz': 'assets/images/dishes/sabzili-salat-yogsiz.jpg',
    'bodring-pomidor-suzma': 'assets/images/dishes/bodring-pomidor-suzma.jpg',
    'karam-bodring-salat': 'assets/images/dishes/karam-bodring-salat.jpg',
    'sutli-guruch-botqa': 'assets/images/dishes/sutli-guruch-botqa.jpg',
    'suli-yormasi-botqasi': 'assets/images/dishes/suli-yormasi-botqasi.jpg',
    'qaynatma-tuxum-kokat': 'assets/images/dishes/qaynatma-tuxum-kokat.jpg',
    'sabzavotli-omlet': 'assets/images/dishes/sabzavotli-omlet.jpg',
    'tvorog-va-asal': 'assets/images/dishes/tvorog-va-asal.jpg',
    'suzma-kokat': 'assets/images/dishes/suzma-kokat.jpg',
    'uy-qatigi': 'assets/images/dishes/uy-qatigi.jpg',
    'tandir-somsa': 'assets/images/dishes/tandir-somsa.jpg',
    'kok-somsa': 'assets/images/dishes/kok-somsa.jpg',
    'obi-non': 'assets/images/dishes/obi-non.jpg',
    'xorazm-patir-non': 'assets/images/dishes/xorazm-patir-non.jpg',
    'ayron-sovuq': 'assets/images/dishes/ayron-sovuq.jpg',
    'yong-oq-orik-gazak': 'assets/images/dishes/yong-oq-orik-gazak.jpg',
    'sabzavotli-parhez-shorva':
        'assets/images/dishes/sabzavotli-parhez-shorva.jpg',
    'tovuq-va-qovoq-pyure': 'assets/images/dishes/tovuq-va-qovoq-pyure.jpg',
    'tvorog-va-pishirilgan-olma':
        'assets/images/dishes/tvorog-va-pishirilgan-olma.jpg',
    'goshtli-qaynatma-bulon': 'assets/images/dishes/goshtli-qaynatma-bulon.jpg',
  };

  static final Map<String, String> _ingredientBySlug =
      IngredientImageAssets.byId;

  // Ordered longest/most-specific phrases first for accurate fuzzy matching.
  static const List<(List<String>, String)> _keywordRules = [
    (
      ['tovuq palov', 'parhez palov'],
      'assets/images/dishes/tovuq-palov-yengil.jpg'
    ),
    (
      ['zigir osh', 'samarqand'],
      'assets/images/dishes/samarqand-zigir-osh.jpg'
    ),
    (
      ['choyxona palov', 'osh', 'palov', 'plov'],
      'assets/images/dishes/choyxona-palov.jpg'
    ),
    (
      ['qovoqli manti', 'qovoq manti'],
      'assets/images/dishes/qovoqli-manti.jpg'
    ),
    (['manti'], 'assets/images/dishes/goshtli-manti.jpg'),
    (['dimlama'], 'assets/images/dishes/dimlama.jpg'),
    (['qozon kabob', 'qozon'], 'assets/images/dishes/qozon-kabob.jpg'),
    (
      ['tovuq shashlik', 'gril tovuq'],
      'assets/images/dishes/tovuq-shashlik.jpg'
    ),
    (['qiyma shashlik', 'lula'], 'assets/images/dishes/qiyma-shashlik.jpg'),
    (['shashlik', 'kabob'], 'assets/images/dishes/mol-goshtli-shashlik.jpg'),
    (['norin', 'naryn'], 'assets/images/dishes/norin.jpg'),
    (['xonim'], 'assets/images/dishes/xonim.jpg'),
    (
      ['chuchvara shorva', 'barak shorva'],
      'assets/images/dishes/chuchvara-shorva.jpg'
    ),
    (['tuxum barak'], 'assets/images/dishes/tuxum-barak-xorazm.jpg'),
    (['chuchvara', 'pelmeni'], 'assets/images/dishes/qaynatma-chuchvara.jpg'),
    (
      ['shivit oshi', 'shivit osh'],
      'assets/images/dishes/shivit-oshi-xorazm.jpg'
    ),
    (['gumma'], 'assets/images/dishes/gumma-xorazm.jpg'),
    (['ijjan'], 'assets/images/dishes/ijjan-xorazm.jpg'),
    (['beshbarmoq'], 'assets/images/dishes/beshbarmoq.jpg'),
    (['dolma', 'kovatok'], 'assets/images/dishes/tok-dolma.jpg'),
    (
      ['amudaryo balig', 'sudak', 'baliq gril', 'bugda baliq'],
      'assets/images/dishes/qovurilgan-amudaryo-baliq.jpg'
    ),
    (
      ['grechka va', 'grechka tovuq', 'bugda tovuq'],
      'assets/images/dishes/grechka-tovuq-kokrak.jpg'
    ),
    (
      ['kotlet', 'guruch va bug'],
      'assets/images/dishes/guruch-bugda-kotlet.jpg'
    ),
    (
      ['tovuq shorva', 'tovuq qaynatma'],
      'assets/images/dishes/tovuq-shorva.jpg'
    ),
    (['mastava'], 'assets/images/dishes/mastava.jpg'),
    (['moshxorda'], 'assets/images/dishes/moshxorda.jpg'),
    (['qovurma lagmon'], 'assets/images/dishes/qovurma-lagmon.jpg'),
    (['lagmon'], 'assets/images/dishes/suyuq-lagmon.jpg'),
    (['ugra'], 'assets/images/dishes/ugra-osh.jpg'),
    (['koza shorva', 'noxat'], 'assets/images/dishes/koza-shorva.jpg'),
    (
      ['sabzavotli parhez shorva', 'sabzavot shorva', 'sabzavotli shorva'],
      'assets/images/dishes/sabzavotli-parhez-shorva.jpg'
    ),
    (
      ['qaynatma bulon', 'bulyon'],
      'assets/images/dishes/goshtli-qaynatma-bulon.jpg'
    ),
    (
      ['qoy goshtli shorva', 'shorva'],
      'assets/images/dishes/qoy-goshtli-shorva.jpg'
    ),
    (['achichuk', 'shakarob'], 'assets/images/dishes/achichuk.jpg'),
    (
      ['baqlajonli salat', 'baqlajon salat'],
      'assets/images/dishes/baqlajonli-salat.jpg'
    ),
    (
      ['sabzili salat', 'sabzi salat'],
      'assets/images/dishes/sabzili-salat-yogsiz.jpg'
    ),
    (
      ['bodring, pomidor va suzma', 'bodring pomidor suzma'],
      'assets/images/dishes/bodring-pomidor-suzma.jpg'
    ),
    (
      ['karam va bodring', 'karam salat'],
      'assets/images/dishes/karam-bodring-salat.jpg'
    ),
    (
      ['sutli guruch', 'shirguruch'],
      'assets/images/dishes/sutli-guruch-botqa.jpg'
    ),
    (
      ['suli yormasi botq', 'suli botqa'],
      'assets/images/dishes/suli-yormasi-botqasi.jpg'
    ),
    (['qaynatma tuxum'], 'assets/images/dishes/qaynatma-tuxum-kokat.jpg'),
    (['omlet', 'quymoq'], 'assets/images/dishes/sabzavotli-omlet.jpg'),
    (
      ['tvorog va pishirilgan olma', 'pishirilgan olma'],
      'assets/images/dishes/tvorog-va-pishirilgan-olma.jpg'
    ),
    (
      ['tvorog, asal', 'tvorog va asal', 'tvorog, orik'],
      'assets/images/dishes/tvorog-va-asal.jpg'
    ),
    (['suzma va kokat', 'suzma kokat'], 'assets/images/dishes/suzma-kokat.jpg'),
    (['uy qatigi'], 'assets/images/dishes/uy-qatigi.jpg'),
    (['kok somsa', 'kokat somsa'], 'assets/images/dishes/kok-somsa.jpg'),
    (['somsa', 'samsa'], 'assets/images/dishes/tandir-somsa.jpg'),
    (['patir'], 'assets/images/dishes/xorazm-patir-non.jpg'),
    (['obi non', 'tandir non'], 'assets/images/dishes/obi-non.jpg'),
    (['ayron'], 'assets/images/dishes/ayron-sovuq.jpg'),
    (
      ['yongoq va quritilgan orik', 'orik gazagi'],
      'assets/images/dishes/yong-oq-orik-gazak.jpg'
    ),
    (
      ['qovoq pyure', 'tovuq va qovoq'],
      'assets/images/dishes/tovuq-va-qovoq-pyure.jpg'
    ),
    // Ingredients
    (['tovuq kokrag'], 'assets/images/ingredients/tovuq-kokragi.webp'),
    (['tovuq son'], 'assets/images/ingredients/tovuq-soni-terisiz.webp'),
    (['mol gosht'], 'assets/images/ingredients/mol-goshti-yogsiz.webp'),
    (['qoy gosht'], 'assets/images/ingredients/qoy-goshti.webp'),
    (
      ['baliq', 'sudak', 'laqqa'],
      'assets/images/ingredients/baliq-sudak-laqqa.webp'
    ),
    (['tuxum'], 'assets/images/ingredients/tuxum.webp'),
    (['lazer guruch'], 'assets/images/ingredients/lazer-guruch.webp'),
    (
      ['alanga guruch', 'guruch'],
      'assets/images/ingredients/alanga-guruch.webp'
    ),
    (['bugdoy uni', 'un'], 'assets/images/ingredients/bugdoy-uni.webp'),
    (['suli yormasi', 'suli'], 'assets/images/ingredients/suli-yormasi.webp'),
    (['grechka'], 'assets/images/ingredients/grechka-qora-bugdoy.webp'),
    (['mosh'], 'assets/images/ingredients/mosh.webp'),
    (['sariq sabzi'], 'assets/images/ingredients/sariq-sabzi.webp'),
    (['qizil sabzi', 'sabzi'], 'assets/images/ingredients/qizil-sabzi.webp'),
    (['piyoz'], 'assets/images/ingredients/piyoz.webp'),
    (['kartoshka'], 'assets/images/ingredients/kartoshka.webp'),
    (['pomidor'], 'assets/images/ingredients/pomidor.webp'),
    (['bodring'], 'assets/images/ingredients/bodring.webp'),
    (['baqlajon'], 'assets/images/ingredients/baqlajon.webp'),
    (['bulgor'], 'assets/images/ingredients/bulgor-qalampiri.webp'),
    (['qovoq'], 'assets/images/ingredients/qovoq.webp'),
    (['karam'], 'assets/images/ingredients/karam.webp'),
    (['shivit', 'ukrop'], 'assets/images/ingredients/shivit-ukrop-kokati.webp'),
    (
      ['ismaloq', 'kokat'],
      'assets/images/ingredients/ismaloq-va-kokatlar.webp'
    ),
    (['qatiq'], 'assets/images/ingredients/qatiq-2-5.webp'),
    (['kefir'], 'assets/images/ingredients/kefir.webp'),
    (['suzma'], 'assets/images/ingredients/suzma-yogsizroq.webp'),
    (['tvorog'], 'assets/images/ingredients/tvorog-5.webp'),
    (['sut'], 'assets/images/ingredients/sut-2-5.webp'),
    (['zigir yog'], 'assets/images/ingredients/zigir-yogi.webp'),
    (
      ['osimlik yog', 'yog'],
      'assets/images/ingredients/osimlik-yogi-kungaboqar-paxta.webp'
    ),
    (['asal'], 'assets/images/ingredients/asal.webp'),
    (['orik'], 'assets/images/ingredients/orik-quritilgan-yangi.webp'),
    (['limon'], 'assets/images/ingredients/limon.webp'),
    (['tok bargi'], 'assets/images/ingredients/tok-bargi.webp'),
    (['yeryongoq'], 'assets/images/ingredients/yeryongoq.webp'),
    (['yongoq'], 'assets/images/ingredients/yongoq.webp'),
    (['olma'], 'assets/images/ingredients/olma-pishirilgan-yangi.webp'),
    (['choy'], 'assets/images/ingredients/kuchli-qora-choy.webp'),
    (['qahva'], 'assets/images/ingredients/qahva.webp'),
    (
      ['gazlangan'],
      'assets/images/ingredients/gazlangan-shirin-ichimliklar.webp'
    ),
    (['energetik'], 'assets/images/ingredients/energetik-ichimliklar.webp'),
    (
      ['shirinlik', 'shakar'],
      'assets/images/ingredients/shirinliklar-va-shakar.webp'
    ),
    (
      ['achchiq', 'ziravor'],
      'assets/images/ingredients/achchiq-ziravorlar.webp'
    ),
    (['dudlangan'], 'assets/images/ingredients/dudlangan-gosht.webp'),
    (['jigar', 'buyrak'], 'assets/images/ingredients/jigar-va-buyrak.webp'),
    (['konserva'], 'assets/images/ingredients/konservalangan-mahsulotlar.webp'),
    (['tuzlama'], 'assets/images/ingredients/shor-tuzlamalar.webp'),
    (
      ['mineral suv', 'suv'],
      'assets/images/ingredients/ishqoriy-mineral-suv.webp'
    ),
    (['sariyog'], 'assets/images/ingredients/sariyog.webp'),
    (['alkogol'], 'assets/images/ingredients/alkogolli-ichimliklar.webp'),
  ];

  static String _norm(String raw) {
    return raw
        .toLowerCase()
        .replaceAll("o'", 'o')
        .replaceAll('o‘', 'o')
        .replaceAll('o’', 'o')
        .replaceAll("g'", 'g')
        .replaceAll('g‘', 'g')
        .replaceAll('g’', 'g')
        .replaceAll("'", '')
        .replaceAll('‘', '')
        .replaceAll('’', '')
        .replaceAll('`', '')
        .replaceAll('ʻ', '')
        .replaceAll('ʼ', '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Returns a bundled `assets/images/...` path if this dish, ingredient, slug,
  /// or static `/static/images/...` URL matches one of our local stock assets.
  static String? resolve({
    String? slug,
    String? name,
    String? imageUrl,
  }) {
    if (slug != null && slug.trim().isNotEmpty) {
      final s = slug.trim().toLowerCase();
      if (_dishBySlug.containsKey(s)) return _dishBySlug[s];
      if (_ingredientBySlug.containsKey(s)) return _safe(_ingredientBySlug[s]);
    }

    if (imageUrl != null && imageUrl.isNotEmpty) {
      final dishMatch =
          RegExp(r'/static/images/dishes/([a-z0-9\-]+)\.(?:png|jpe?g)')
              .firstMatch(imageUrl);
      if (dishMatch != null) {
        final found = _dishBySlug[dishMatch.group(1)!];
        if (found != null) return found;
      }
      final ingMatch =
          RegExp(r'/static/images/ingredients/([a-z0-9\-]+)\.(?:png|jpe?g)')
              .firstMatch(imageUrl);
      if (ingMatch != null) {
        final found = _ingredientBySlug[ingMatch.group(1)!];
        if (found != null) return _safe(found);
      }
    }

    if (name != null && name.trim().isNotEmpty) {
      final norm = _norm(name);
      final slugCandidate = norm.replaceAll(RegExp(r'[^a-z0-9]+'), '-');
      if (_dishBySlug.containsKey(slugCandidate)) {
        return _dishBySlug[slugCandidate];
      }
      if (_ingredientBySlug.containsKey(slugCandidate)) {
        return _safe(_ingredientBySlug[slugCandidate]);
      }
      for (final (patterns, assetPath) in _keywordRules) {
        for (final p in patterns) {
          if (norm.contains(p)) return _safe(assetPath);
        }
      }
    }

    return null;
  }
}

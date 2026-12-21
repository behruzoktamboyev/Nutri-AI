import '../../features/ingredients/domain/ingredient_image_resolver.dart';

/// Resolves food & ingredient titles, slugs, or backend static URLs directly
/// to bundled `mobile/assets/images/` JPEGs so every food card displays an
/// instant, crisp local photograph offline and online.
abstract final class FoodImageAssets {
  static String? _safe(String? path) {
    if (path == null) return null;
    final match =
        RegExp(r'assets/images/ingredients/([^/]+)\.jpg$').firstMatch(path);
    if (match != null &&
        IngredientImageResolver.isBlockedSlug(match.group(1)!)) {
      return null;
    }
    return path;
  }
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

  static const Map<String, String> _ingredientBySlug = {
    'mol-goshti-yogsiz': 'assets/images/ingredients/mol-goshti-yogsiz.jpg',
    'qoy-goshti': 'assets/images/ingredients/qoy-goshti.jpg',
    'tovuq-kokragi': 'assets/images/ingredients/tovuq-kokragi.jpg',
    'tovuq-soni-terisiz': 'assets/images/ingredients/tovuq-soni-terisiz.jpg',
    'baliq-sudak-laqqa': 'assets/images/ingredients/baliq-sudak-laqqa.jpg',
    'tuxum': 'assets/images/ingredients/tuxum.jpg',
    'alanga-guruch': 'assets/images/ingredients/alanga-guruch.jpg',
    'lazer-guruch': 'assets/images/ingredients/lazer-guruch.jpg',
    'bugdoy-uni': 'assets/images/ingredients/bugdoy-uni.jpg',
    'suli-yormasi': 'assets/images/ingredients/suli-yormasi.jpg',
    'grechka-qora-bugdoy': 'assets/images/ingredients/grechka-qora-bugdoy.jpg',
    'mosh': 'assets/images/ingredients/mosh.jpg',
    'noxat': 'assets/images/ingredients/noxat.jpg',
    'sariq-sabzi': 'assets/images/ingredients/sariq-sabzi.jpg',
    'qizil-sabzi': 'assets/images/ingredients/qizil-sabzi.jpg',
    'piyoz': 'assets/images/ingredients/piyoz.jpg',
    'kartoshka': 'assets/images/ingredients/kartoshka.jpg',
    'pomidor': 'assets/images/ingredients/pomidor.jpg',
    'bodring': 'assets/images/ingredients/bodring.jpg',
    'baqlajon': 'assets/images/ingredients/baqlajon.jpg',
    'bulgor-qalampiri': 'assets/images/ingredients/bulgor-qalampiri.jpg',
    'qovoq': 'assets/images/ingredients/qovoq.jpg',
    'karam': 'assets/images/ingredients/karam.jpg',
    'shivit-ukrop-kokati': 'assets/images/ingredients/shivit-ukrop-kokati.jpg',
    'ismaloq-va-kokatlar': 'assets/images/ingredients/ismaloq-va-kokatlar.jpg',
    'qatiq-2-5': 'assets/images/ingredients/qatiq-2-5.jpg',
    'suzma-yogsizroq': 'assets/images/ingredients/suzma-yogsizroq.jpg',
    'tvorog-5': 'assets/images/ingredients/tvorog-5.jpg',
    'sut-2-5': 'assets/images/ingredients/sut-2-5.jpg',
    'osimlik-yogi-kungaboqar-paxta':
        'assets/images/ingredients/osimlik-yogi-kungaboqar-paxta.jpg',
    'zigir-yogi': 'assets/images/ingredients/zigir-yogi.jpg',
    'asal': 'assets/images/ingredients/asal.jpg',
    'orik-quritilgan-yangi':
        'assets/images/ingredients/orik-quritilgan-yangi.jpg',
    'limon': 'assets/images/ingredients/limon.jpg',
    'tok-bargi': 'assets/images/ingredients/tok-bargi.jpg',
    'yongoq': 'assets/images/ingredients/yongoq.jpg',
    'yeryongoq': 'assets/images/ingredients/yeryongoq.jpg',
    'olma-pishirilgan-yangi':
        'assets/images/ingredients/olma-pishirilgan-yangi.jpg',
    'kuchli-qora-choy': 'assets/images/ingredients/kuchli-qora-choy.jpg',
    'qahva': 'assets/images/ingredients/qahva.jpg',
    'gazlangan-shirin-ichimliklar':
        'assets/images/ingredients/gazlangan-shirin-ichimliklar.jpg',
    'energetik-ichimliklar':
        'assets/images/ingredients/energetik-ichimliklar.jpg',
    'shirinliklar-va-shakar':
        'assets/images/ingredients/shirinliklar-va-shakar.jpg',
    'achchiq-ziravorlar': 'assets/images/ingredients/achchiq-ziravorlar.jpg',
    'dudlangan-gosht': 'assets/images/ingredients/dudlangan-gosht.jpg',
    'jigar-va-buyrak': 'assets/images/ingredients/jigar-va-buyrak.jpg',
    'konservalangan-mahsulotlar':
        'assets/images/ingredients/konservalangan-mahsulotlar.jpg',
    'shor-tuzlamalar': 'assets/images/ingredients/shor-tuzlamalar.jpg',
    'ishqoriy-mineral-suv':
        'assets/images/ingredients/ishqoriy-mineral-suv.jpg',
    'sariyog': 'assets/images/ingredients/sariyog.jpg',
    'alkogolli-ichimliklar':
        'assets/images/ingredients/alkogolli-ichimliklar.jpg',
  };

  // Ordered longest/most-specific phrases first for accurate fuzzy matching.
  static const List<(List<String>, String)> _keywordRules = [
    (['tovuq palov', 'parhez palov'], 'assets/images/dishes/tovuq-palov-yengil.jpg'),
    (['zigir osh', 'samarqand'], 'assets/images/dishes/samarqand-zigir-osh.jpg'),
    (['choyxona palov', 'osh', 'palov', 'plov'], 'assets/images/dishes/choyxona-palov.jpg'),
    (['qovoqli manti', 'qovoq manti'], 'assets/images/dishes/qovoqli-manti.jpg'),
    (['manti'], 'assets/images/dishes/goshtli-manti.jpg'),
    (['dimlama'], 'assets/images/dishes/dimlama.jpg'),
    (['qozon kabob', 'qozon'], 'assets/images/dishes/qozon-kabob.jpg'),
    (['tovuq shashlik', 'gril tovuq'], 'assets/images/dishes/tovuq-shashlik.jpg'),
    (['qiyma shashlik', 'lula'], 'assets/images/dishes/qiyma-shashlik.jpg'),
    (['shashlik', 'kabob'], 'assets/images/dishes/mol-goshtli-shashlik.jpg'),
    (['norin', 'naryn'], 'assets/images/dishes/norin.jpg'),
    (['xonim'], 'assets/images/dishes/xonim.jpg'),
    (['chuchvara shorva', 'barak shorva'], 'assets/images/dishes/chuchvara-shorva.jpg'),
    (['tuxum barak'], 'assets/images/dishes/tuxum-barak-xorazm.jpg'),
    (['chuchvara', 'pelmeni'], 'assets/images/dishes/qaynatma-chuchvara.jpg'),
    (['shivit oshi', 'shivit osh'], 'assets/images/dishes/shivit-oshi-xorazm.jpg'),
    (['gumma'], 'assets/images/dishes/gumma-xorazm.jpg'),
    (['ijjan'], 'assets/images/dishes/ijjan-xorazm.jpg'),
    (['beshbarmoq'], 'assets/images/dishes/beshbarmoq.jpg'),
    (['dolma', 'kovatok'], 'assets/images/dishes/tok-dolma.jpg'),
    (['amudaryo balig', 'sudak', 'baliq gril', 'bugda baliq'], 'assets/images/dishes/qovurilgan-amudaryo-baliq.jpg'),
    (['grechka va', 'grechka tovuq', 'bugda tovuq'], 'assets/images/dishes/grechka-tovuq-kokrak.jpg'),
    (['kotlet', 'guruch va bug'], 'assets/images/dishes/guruch-bugda-kotlet.jpg'),
    (['tovuq shorva', 'tovuq qaynatma'], 'assets/images/dishes/tovuq-shorva.jpg'),
    (['mastava'], 'assets/images/dishes/mastava.jpg'),
    (['moshxorda'], 'assets/images/dishes/moshxorda.jpg'),
    (['qovurma lagmon'], 'assets/images/dishes/qovurma-lagmon.jpg'),
    (['lagmon'], 'assets/images/dishes/suyuq-lagmon.jpg'),
    (['ugra'], 'assets/images/dishes/ugra-osh.jpg'),
    (['koza shorva', 'noxat'], 'assets/images/dishes/koza-shorva.jpg'),
    (['sabzavotli parhez shorva', 'sabzavot shorva', 'sabzavotli shorva'], 'assets/images/dishes/sabzavotli-parhez-shorva.jpg'),
    (['qaynatma bulon', 'bulyon'], 'assets/images/dishes/goshtli-qaynatma-bulon.jpg'),
    (['qoy goshtli shorva', 'shorva'], 'assets/images/dishes/qoy-goshtli-shorva.jpg'),
    (['achichuk', 'shakarob'], 'assets/images/dishes/achichuk.jpg'),
    (['baqlajonli salat', 'baqlajon salat'], 'assets/images/dishes/baqlajonli-salat.jpg'),
    (['sabzili salat', 'sabzi salat'], 'assets/images/dishes/sabzili-salat-yogsiz.jpg'),
    (['bodring, pomidor va suzma', 'bodring pomidor suzma'], 'assets/images/dishes/bodring-pomidor-suzma.jpg'),
    (['karam va bodring', 'karam salat'], 'assets/images/dishes/karam-bodring-salat.jpg'),
    (['sutli guruch', 'shirguruch'], 'assets/images/dishes/sutli-guruch-botqa.jpg'),
    (['suli yormasi botq', 'suli botqa'], 'assets/images/dishes/suli-yormasi-botqasi.jpg'),
    (['qaynatma tuxum'], 'assets/images/dishes/qaynatma-tuxum-kokat.jpg'),
    (['omlet', 'quymoq'], 'assets/images/dishes/sabzavotli-omlet.jpg'),
    (['tvorog va pishirilgan olma', 'pishirilgan olma'], 'assets/images/dishes/tvorog-va-pishirilgan-olma.jpg'),
    (['tvorog, asal', 'tvorog va asal', 'tvorog, orik'], 'assets/images/dishes/tvorog-va-asal.jpg'),
    (['suzma va kokat', 'suzma kokat'], 'assets/images/dishes/suzma-kokat.jpg'),
    (['uy qatigi'], 'assets/images/dishes/uy-qatigi.jpg'),
    (['kok somsa', 'kokat somsa'], 'assets/images/dishes/kok-somsa.jpg'),
    (['somsa', 'samsa'], 'assets/images/dishes/tandir-somsa.jpg'),
    (['patir'], 'assets/images/dishes/xorazm-patir-non.jpg'),
    (['obi non', 'tandir non'], 'assets/images/dishes/obi-non.jpg'),
    (['ayron'], 'assets/images/dishes/ayron-sovuq.jpg'),
    (['yongoq va quritilgan orik', 'orik gazagi'], 'assets/images/dishes/yong-oq-orik-gazak.jpg'),
    (['qovoq pyure', 'tovuq va qovoq'], 'assets/images/dishes/tovuq-va-qovoq-pyure.jpg'),
    // Ingredients
    (['tovuq kokrag'], 'assets/images/ingredients/tovuq-kokragi.jpg'),
    (['tovuq son'], 'assets/images/ingredients/tovuq-soni-terisiz.jpg'),
    (['mol gosht'], 'assets/images/ingredients/mol-goshti-yogsiz.jpg'),
    (['qoy gosht'], 'assets/images/ingredients/qoy-goshti.jpg'),
    (['baliq', 'sudak', 'laqqa'], 'assets/images/ingredients/baliq-sudak-laqqa.jpg'),
    (['tuxum'], 'assets/images/ingredients/tuxum.jpg'),
    (['lazer guruch'], 'assets/images/ingredients/lazer-guruch.jpg'),
    (['alanga guruch', 'guruch'], 'assets/images/ingredients/alanga-guruch.jpg'),
    (['bugdoy uni', 'un'], 'assets/images/ingredients/bugdoy-uni.jpg'),
    (['suli yormasi', 'suli'], 'assets/images/ingredients/suli-yormasi.jpg'),
    (['grechka'], 'assets/images/ingredients/grechka-qora-bugdoy.jpg'),
    (['mosh'], 'assets/images/ingredients/mosh.jpg'),
    (['sariq sabzi'], 'assets/images/ingredients/sariq-sabzi.jpg'),
    (['qizil sabzi', 'sabzi'], 'assets/images/ingredients/qizil-sabzi.jpg'),
    (['piyoz'], 'assets/images/ingredients/piyoz.jpg'),
    (['kartoshka'], 'assets/images/ingredients/kartoshka.jpg'),
    (['pomidor'], 'assets/images/ingredients/pomidor.jpg'),
    (['bodring'], 'assets/images/ingredients/bodring.jpg'),
    (['baqlajon'], 'assets/images/ingredients/baqlajon.jpg'),
    (['bulgor'], 'assets/images/ingredients/bulgor-qalampiri.jpg'),
    (['qovoq'], 'assets/images/ingredients/qovoq.jpg'),
    (['karam'], 'assets/images/ingredients/karam.jpg'),
    (['shivit', 'ukrop'], 'assets/images/ingredients/shivit-ukrop-kokati.jpg'),
    (['ismaloq', 'kokat'], 'assets/images/ingredients/ismaloq-va-kokatlar.jpg'),
    (['qatiq', 'kefir'], 'assets/images/ingredients/qatiq-2-5.jpg'),
    (['suzma'], 'assets/images/ingredients/suzma-yogsizroq.jpg'),
    (['tvorog'], 'assets/images/ingredients/tvorog-5.jpg'),
    (['sut'], 'assets/images/ingredients/sut-2-5.jpg'),
    (['zigir yog'], 'assets/images/ingredients/zigir-yogi.jpg'),
    (['osimlik yog', 'yog'], 'assets/images/ingredients/osimlik-yogi-kungaboqar-paxta.jpg'),
    (['asal'], 'assets/images/ingredients/asal.jpg'),
    (['orik'], 'assets/images/ingredients/orik-quritilgan-yangi.jpg'),
    (['limon'], 'assets/images/ingredients/limon.jpg'),
    (['tok bargi'], 'assets/images/ingredients/tok-bargi.jpg'),
    (['yeryongoq'], 'assets/images/ingredients/yeryongoq.jpg'),
    (['yongoq'], 'assets/images/ingredients/yongoq.jpg'),
    (['olma'], 'assets/images/ingredients/olma-pishirilgan-yangi.jpg'),
    (['choy'], 'assets/images/ingredients/kuchli-qora-choy.jpg'),
    (['qahva'], 'assets/images/ingredients/qahva.jpg'),
    (['gazlangan'], 'assets/images/ingredients/gazlangan-shirin-ichimliklar.jpg'),
    (['energetik'], 'assets/images/ingredients/energetik-ichimliklar.jpg'),
    (['shirinlik', 'shakar'], 'assets/images/ingredients/shirinliklar-va-shakar.jpg'),
    (['achchiq', 'ziravor'], 'assets/images/ingredients/achchiq-ziravorlar.jpg'),
    (['dudlangan'], 'assets/images/ingredients/dudlangan-gosht.jpg'),
    (['jigar', 'buyrak'], 'assets/images/ingredients/jigar-va-buyrak.jpg'),
    (['konserva'], 'assets/images/ingredients/konservalangan-mahsulotlar.jpg'),
    (['tuzlama'], 'assets/images/ingredients/shor-tuzlamalar.jpg'),
    (['mineral suv', 'suv'], 'assets/images/ingredients/ishqoriy-mineral-suv.jpg'),
    (['sariyog'], 'assets/images/ingredients/sariyog.jpg'),
    (['alkogol'], 'assets/images/ingredients/alkogolli-ichimliklar.jpg'),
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

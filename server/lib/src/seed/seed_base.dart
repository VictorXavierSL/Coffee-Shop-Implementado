import 'package:postgres/postgres.dart';

import '../auth/password_hasher.dart';
import '../db/database.dart';
import '../legal/legal_texts.dart';

/// Seed base da 002 (data-model.md, seção "Seed base"): Palmas-TO, preços em R$, loja na
/// Praça dos Girassóis. A senha da conta de demonstração vira hash bcrypt na hora.
class SeedBase {
  SeedBase(this._db, this._hasher);

  final Database _db;
  final PasswordHasher _hasher;

  static const demoEmail = 'ana@coffee.dev';
  static const demoUsername = 'ana';
  static const demoPassword = '123456';

  /// Contas de demonstração da onda 2 (005 e 014-A; listadas no README).
  static const googleEmail = 'bia.google@coffee.dev';
  static const appleEmail = 'caio.apple@coffee.dev';
  static const noAddressEmail = 'davi@coffee.dev';
  static const noAddressUsername = 'davi';

  /// Tabelas de dados (o reset as esvazia; `schema_migrations` fica).
  static const dataTables = [
    'cep_lookups',
    'addresses',
    'legal_acceptances',
    'legal_documents',
    'user_avatars',
    'demo_inbox',
    'password_resets',
    'external_identities',
    'ip_attempts',
    'remembered_devices',
    'idempotency_keys',
    'order_items',
    'orders',
    'sessions',
    'login_attempts',
    'product_sizes',
    'products',
    'promotions',
    'categories',
    'settings',
    'users',
  ];

  /// Aplica o seed só se o banco estiver vazio (subida do servidor). Devolve `true` se aplicou.
  Future<bool> seedIfEmpty() async {
    final rows = await _db.query('SELECT count(*) FROM users');
    if ((rows.first[0] as int) > 0) return false;
    final hash = _hasher.hash(demoPassword);
    await _db.transaction((tx) => _apply(tx, hash));
    return true;
  }

  /// Base criada por um seed anterior (onda 1: sem Termos nem aceites). As migrações novas sobem,
  /// mas sem os dados da onda 2 todas as contas ficariam barradas no aceite (`403`). Como a base
  /// é só de demonstração, restaura ao seed atual uma vez. Devolve `true` se restaurou.
  Future<bool> upgradeIfOutdated() async {
    final users = await _db.query('SELECT count(*) FROM users');
    if ((users.first[0] as int) == 0) return false;
    final docs = await _db.query('SELECT count(*) FROM legal_documents');
    if ((docs.first[0] as int) > 0) return false;
    await reset();
    return true;
  }

  /// Restaura o banco ao seed numa transação só (T031). Devolve o tempo gasto.
  Future<Duration> reset() async {
    final watch = Stopwatch()..start();
    final hash = _hasher.hash(demoPassword); // fora da transação (research S11: transação curta)
    await _db.transaction((tx) async {
      await tx.execute('TRUNCATE ${dataTables.join(', ')} RESTART IDENTITY CASCADE');
      await _apply(tx, hash);
    });
    return watch.elapsed;
  }

  Future<void> _apply(TxSession tx, String passwordHash) async {
    Future<void> run(String sql, Map<String, Object?> params) =>
        tx.execute(Sql.named(sql), parameters: params);

    for (final s in const {
      'delivery_fee_original': '7.00',
      'delivery_fee': '5.00',
      'courier_name': 'Carlos Lima',
      'courier_phone': '(63) 90000-0000',
      'store_name': 'Coffee Shop Praça dos Girassóis',
    }.entries) {
      await run('INSERT INTO settings (key, value) VALUES (@k, @v)', {'k': s.key, 'v': s.value});
    }

    // Contas (005, 021-A, 014-A): Ana por senha; Bia (Google) e Caio (Apple) sem senha; Davi sem
    // endereço, para testar o cadastro obrigatório. Todas já aceitaram os termos 1.0.
    const users = [
      ('u_1', 'Ana Souza', demoEmail, demoUsername, 'password', true, '2026-03-14T10:00:00Z'),
      ('u_bia', 'Bia Google', googleEmail, 'bia', 'google', false, '2026-06-01T10:00:00Z'),
      ('u_caio', 'Caio Apple', appleEmail, 'caio', 'apple', false, '2026-07-01T10:00:00Z'),
      ('u_davi', 'Davi Sem Endereço', noAddressEmail, noAddressUsername, 'password', true, '2026-11-01T10:00:00Z'),
    ];
    for (final u in users) {
      await run('''
        INSERT INTO users (id, name, email, username, password_hash, role, avatar_url, member_since,
                           provider, email_confirmed_at)
        VALUES (@id, @name, @email, @username, @hash, 'cliente', NULL, @since, @provider, @since)''', {
        'id': u.$1,
        'name': u.$2,
        'email': u.$3,
        'username': u.$4,
        'hash': TypedValue(Type.text, u.$6 ? passwordHash : null),
        'since': DateTime.parse(u.$7),
        'provider': u.$5,
      });
    }
    for (final e in const [('google', 'demo-google-bia', 'u_bia'), ('apple', 'demo-apple-caio', 'u_caio')]) {
      await run('''
        INSERT INTO external_identities (provider, subject, user_id, created_at)
        VALUES (@p, @s, @u, '2026-06-01T10:00:00Z')''', {'p': e.$1, 's': e.$2, 'u': e.$3});
    }

    // Termos, Política e Créditos 1.0 (021-A) e o aceite das contas de demonstração.
    for (final d in [
      ('terms', LegalTexts.termsTitle, LegalTexts.terms),
      ('privacy', LegalTexts.privacyTitle, LegalTexts.privacy),
      ('credits', LegalTexts.creditsTitle, LegalTexts.credits),
    ]) {
      await run('''
        INSERT INTO legal_documents (type, version, title, body, changes_summary, effective_at)
        VALUES (@type, @version, @title, @body, NULL, @at)''',
          {'type': d.$1, 'version': LegalTexts.version, 'title': d.$2, 'body': d.$3, 'at': LegalTexts.effectiveAt});
    }
    for (final a in const [('u_1', 'register'), ('u_bia', 'google'), ('u_caio', 'apple'), ('u_davi', 'register')]) {
      await run('''
        INSERT INTO legal_acceptances (id, user_id, terms_version, privacy_version, accepted_at, origin)
        VALUES (@id, @user, @v, @v, @at, @origin)''',
          {'id': 'acc_${a.$1}', 'user': a.$1, 'v': LegalTexts.version, 'at': LegalTexts.effectiveAt, 'origin': a.$2});
    }

    // Endereços reais de Palmas (014-A, CEPs conferidos no ViaCEP em 2026-12-02). Davi fica sem.
    for (final a in seedAddresses) {
      await run('''
        INSERT INTO addresses (user_id, cep, street, district, block, lot, complement, reference, city, state,
                               point_status, cep_source, updated_at)
        VALUES (@user, @cep, @street, @district, @block, @lot, NULL, NULL, 'Palmas', 'TO', 'pending', 'viacep', @at)''', {
        'user': a.userId,
        'cep': a.cep,
        'street': a.street,
        'district': a.district,
        'block': a.block,
        'lot': a.lot,
        'at': LegalTexts.effectiveAt,
      });
      await run('UPDATE users SET address_title = @title, address_line = @line WHERE id = @user',
          {'title': 'Casa', 'line': a.formatted, 'user': a.userId});
    }
    const categories = [('machiato', 'Machiato'), ('latte', 'Latte'), ('americano', 'Americano')];
    for (var i = 0; i < categories.length; i++) {
      await run('INSERT INTO categories (id, name, position) VALUES (@id, @name, @pos)',
          {'id': categories[i].$1, 'name': categories[i].$2, 'pos': i});
    }

    await run('''
      INSERT INTO promotions (id, tag, title, image_url, position)
      VALUES ('promo_bogo', 'Promo', 'Leve 2, pague 1', 'assets/images/banner.png', 0)''', {});

    for (var i = 0; i < _products.length; i++) {
      final p = _products[i];
      await run('''
        INSERT INTO products (id, category_id, name, subtitle, description, rating, review_count,
                              image_url, features, is_available, position)
        VALUES (@id, @cat, @name, @sub, @desc, @rating, @reviews, @img, @features, @available, @pos)''', {
        'id': p.id,
        'cat': p.category,
        'name': p.name,
        'sub': p.subtitle,
        'desc': p.description,
        'rating': TypedValue(Type.numeric, p.rating.toString()),
        'reviews': p.reviews,
        'img': p.image,
        'features': TypedValue(Type.textArray, p.features),
        'available': p.available,
        'pos': i,
      });
      for (final size in [('S', p.prices.$1), ('M', p.prices.$2), ('L', p.prices.$3)]) {
        await run('INSERT INTO product_sizes (product_id, code, price) VALUES (@id, @code, @price)', {
          'id': p.id,
          'code': size.$1,
          'price': TypedValue(Type.numeric, centsText(size.$2)),
        });
      }
    }

    // Histórico da Ana: ord_1001 (entrega) e ord_1002 (retirada), ambos entregues.
    await run('''
      INSERT INTO orders (id, user_id, status, delivery_type, address_title, address_line, payment_method,
                          subtotal, delivery_fee_original, delivery_fee, discount, discount_label, total,
                          estimated_minutes, courier_name, courier_phone, created_at)
      VALUES ('ord_1001', 'u_1', 'delivered', 'deliver', 'Casa',
              'Quadra 104 Norte, Alameda 5, Lote 10, Plano Diretor Norte, Palmas-TO', 'pix',
              29.80, 7.00, 5.00, 2.00, '1 desconto aplicado', 34.80, 0,
              'Carlos Lima', '(63) 90000-0000', '2026-11-20T15:30:00Z')''', {});
    await run('''
      INSERT INTO order_items (order_id, line, product_id, name, size, quantity, unit_price)
      VALUES ('ord_1001', 1, 'p_caffe_mocha', 'Caffe Mocha', 'M', 2, 14.90)''', {});
    await run('''
      INSERT INTO orders (id, user_id, status, delivery_type, payment_method,
                          subtotal, delivery_fee_original, delivery_fee, discount, discount_label, total,
                          estimated_minutes, created_at)
      VALUES ('ord_1002', 'u_1', 'delivered', 'pick_up', 'debit',
              9.90, 0, 0, 0, NULL, 9.90, 0, '2026-11-25T09:10:00Z')''', {});
    await run('''
      INSERT INTO order_items (order_id, line, product_id, name, size, quantity, unit_price)
      VALUES ('ord_1002', 1, 'p_americano', 'Americano', 'M', 1, 9.90)''', {});

    // O próximo pedido continua depois do histórico do seed: ord_1003.
    await run("SELECT setval('order_seq', 1002, true)", {});
  }

  /// 1490 → "14.90".
  static String centsText(int cents) => '${cents ~/ 100}.${(cents % 100).toString().padLeft(2, '0')}';

  static const _products = [
    _P('p_caffe_mocha', 'latte', 'Caffe Mocha', 'Espuma cremosa',
        'Espresso com chocolate e leite vaporizado, coberto por uma espuma cremosa e acabamento em latte art.',
        4.8, 230, 'assets/images/coffee_1.png', (1290, 1490, 1790), ['fast_delivery', 'quality_bean', 'extra_milk'], true),
    _P('p_flat_white', 'latte', 'Flat White', 'Espresso',
        'Espresso duplo com uma fina camada de leite vaporizado e microespuma aveludada.',
        4.8, 184, 'assets/images/coffee_2.png', (1090, 1290, 1590), ['fast_delivery', 'quality_bean'], true),
    _P('p_mocha_fusi', 'machiato', 'Mocha Fusi', 'Gelado ou quente',
        'Fusão de espresso, chocolate meio amargo e leite, servido quente ou gelado.',
        4.8, 97, 'assets/images/coffee_3.png', (1690, 1890, 2190), ['quality_bean', 'extra_milk'], true),
    _P('p_caffe_panna', 'americano', 'Caffe Panna', 'Com chantilly',
        'Espresso coberto com chantilly fresco — doce, intenso e cremoso.',
        4.8, 121, 'assets/images/coffee_4.png', (1390, 1590, 1890), ['fast_delivery', 'extra_milk'], true),
    _P('p_caramel_machiato', 'machiato', 'Caramel Machiato', 'Calda de caramelo',
        'Leite vaporizado com baunilha, marcado com espresso e finalizado com calda de caramelo.',
        4.7, 152, 'assets/images/coffee_1.png', (1390, 1590, 1890), ['quality_bean', 'extra_milk'], true),
    _P('p_americano', 'americano', 'Americano', 'Café longo',
        'Espresso diluído em água quente: encorpado, aromático e sem leite.',
        4.6, 88, 'assets/images/coffee_2.png', (790, 990, 1290), ['fast_delivery', 'quality_bean'], true),
    _P('p_iced_latte', 'latte', 'Iced Latte', 'Com leite de aveia',
        'Espresso sobre gelo com leite de aveia cremoso.',
        4.5, 64, 'assets/images/coffee_3.png', (1190, 1390, 1690), ['extra_milk'], false),
  ];
}

class _P {
  const _P(this.id, this.category, this.name, this.subtitle, this.description, this.rating, this.reviews,
      this.image, this.prices, this.features, this.available);
  final String id;
  final String category;
  final String name;
  final String subtitle;
  final String description;
  final double rating;
  final int reviews;
  final String image;
  final (int, int, int) prices;
  final List<String> features;
  final bool available;
}

/// Endereço do seed (014-A). [formatted] é a linha usada também em `users.address_line` (onda 1).
class SeedAddress {
  const SeedAddress(this.userId, this.cep, this.street, this.district, this.block, this.lot);
  final String userId;
  final String cep;
  final String street;
  final String district;
  final String block;
  final String lot;

  String get formatted => '$block, $street, Lote $lot, $district, Palmas-TO';
}

/// Ana no Plano Diretor Norte (a mesma linha da onda 1), Bia no Taquaralto, Caio no Plano Diretor Sul.
const seedAddresses = [
  SeedAddress('u_1', '77006002', 'Alameda 5', 'Plano Diretor Norte', 'Quadra 104 Norte', '10'),
  SeedAddress('u_bia', '77064540', 'Rua 1', 'Centro (Taquaralto)', 'Quadra 12', '5'),
  SeedAddress('u_caio', '77015202', 'Avenida NS 1', 'Plano Diretor Sul', 'ACSU SO 20', '3'),
];

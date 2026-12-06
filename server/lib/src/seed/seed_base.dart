import 'package:postgres/postgres.dart';

import '../map/map_provider.dart';
import '../auth/password_hasher.dart';
import '../catalog/search_text.dart';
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

  /// Conta ADM de demonstração (024 FR-009, A-2): só entra com senha.
  static const adminId = 'u_admin';
  static const adminEmail = 'admin@coffee.dev';
  static const adminUsername = 'admin';

  /// Contas das inter telas da 030 (senha `123456`): em análise e bloqueada.
  static const reviewEmail = 'cliente_analise@coffee.dev';
  static const reviewUsername = 'cliente_analise';
  static const blockedEmail = 'cliente_bloqueado@coffee.dev';
  static const blockedUsername = 'cliente_bloqueado';
  static const blockedReason = 'Uso indevido de cupons';

  /// Conta do entregador de demonstração (028): só entra com senha.
  static const courierId = 'u_entregador';
  static const courierEmail = 'entregador@coffee.dev';
  static const courierUsername = 'entregador';

  /// Tabelas de dados (o reset as esvazia; `schema_migrations` fica).
  static const dataTables = [
    'delivery_marks', // 028
    'courier_positions',
    'product_images', // 025
    'coupon_categories',
    'coupon_sizes',
    'demo_inter_screen_seen', // 024 (inter telas forçadas)
    'demo_inter_screens',
    'access_denials', // 024
    'audit_log', // 024
    'notifications', // 020
    'order_ratings', // 019
    'invoices',
    'delivery_reviews',
    'map_geocodes',
    'map_routes',
    'pix_charges',
    'product_extras',
    'extras',
    'customization_options',
    'refunds',
    'payment_attempts',
    'cart_lines',
    'carts',
    'saved_cards',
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
    'product_reviews',
    'favorites',
    'product_sizes',
    'products',
    'beans',
    'coupon_attempts',
    'account_coupons',
    'coupon_products',
    'coupons',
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
    // Onda 3 (006 research R13): base sem grãos (ondas 1 e 2) também é restaurada.
    final beans = await _db.query('SELECT count(*) FROM beans');
    // Onda 4 (007 data-model): base sem a marca de cenário do Mocha Fusi também é restaurada.
    final scenario = await _db.query("SELECT count(*) FROM products WHERE id = 'p_mocha_fusi' AND payment_scenario IS NOT NULL");
    // 022-A: base sem os cupons de demonstração também é restaurada.
    final coupons = await _db.query('SELECT count(*) FROM coupons');
    // 008: base sem a taxa pela distância também é restaurada.
    final mapFee = await _db.query("SELECT count(*) FROM settings WHERE key = 'delivery_fee_per_km'");
    // 016: base sem a taxa de cancelamento também é restaurada.
    final cancelFee = await _db.query("SELECT count(*) FROM settings WHERE key = 'cancellation_fee_percent'");
    // 017: base sem as políticas de cancelamento também é restaurada.
    final cancelPolicy = await _db.query("SELECT count(*) FROM legal_documents WHERE type = 'cancellation'");
    // 018: base sem o emitente fictício também é restaurada.
    final fiscal = await _db.query("SELECT count(*) FROM settings WHERE key = 'fiscal_cnpj'");
    // 024: base sem a conta ADM de demonstração também é restaurada.
    final admin = await _db.query("SELECT count(*) FROM users WHERE id = 'u_admin' AND role = 'adm'");
    // 030: base sem as contas em análise e bloqueada também é restaurada.
    final states = await _db.query("SELECT count(*) FROM users WHERE id = 'u_cliente_bloqueado' AND status = 'suspended'");
    // 028: base sem a conta do entregador também é restaurada.
    final courier = await _db.query("SELECT count(*) FROM users WHERE id = 'u_entregador' AND role = 'entregador'");
    if ((docs.first[0] as int) > 0 &&
        (beans.first[0] as int) > 0 &&
        (scenario.first[0] as int) > 0 &&
        (coupons.first[0] as int) > 0 &&
        (mapFee.first[0] as int) > 0 &&
        (cancelFee.first[0] as int) > 0 &&
        (cancelPolicy.first[0] as int) > 0 &&
        (fiscal.first[0] as int) > 0 &&
        (admin.first[0] as int) > 0 &&
        (states.first[0] as int) > 0 &&
        (courier.first[0] as int) > 0) {
      return false;
    }
    await reset();
    return true;
  }

  /// Restaura o banco ao seed numa transação só (T031). Devolve o tempo gasto.
  Future<Duration> reset() async {
    final watch = Stopwatch()..start();
    final hash = _hasher.hash(demoPassword); // fora da transação (research S11: transação curta)
    // 009 T026: o `TRUNCATE` trava todas as tabelas, e a emissão das notas do seed (que roda sozinha
    // logo depois de um reset) pode estar no meio. O Postgres desfaz um dos dois (deadlock 40P01);
    // se for o reset, ele tenta de novo, já que a transação inteira foi desfeita.
    for (var tentativa = 1;; tentativa++) {
      try {
        await _db.transaction((tx) async {
          await tx.execute('TRUNCATE ${dataTables.join(', ')} RESTART IDENTITY CASCADE');
          await tx.execute('ALTER SEQUENCE invoice_number_seq RESTART WITH 1'); // 018
          await tx.execute('ALTER SEQUENCE notification_seq RESTART WITH 1'); // 020
          await _apply(tx, hash);
        });
        return watch.elapsed;
      } on ServerException catch (e) {
        if (e.code != '40P01' || tentativa >= 5) rethrow;
      }
    }
  }

  Future<void> _apply(TxSession tx, String passwordHash) async {
    Future<void> run(String sql, Map<String, Object?> params) =>
        tx.execute(Sql.named(sql), parameters: params);

    for (final s in const {
      'delivery_fee_original': '7.00',
      'delivery_fee': '5.00',
      // 008 FR-010 (A-3): taxa pela distância.
      'delivery_fee_base': '5.00',
      'delivery_fee_base_km': '3',
      'delivery_fee_per_km': '1.00',
      'delivery_fee_max': '15.00',
      // 016/017: taxa de cancelamento depois do preparo (a 025 ajusta).
      'cancellation_fee_percent': '10',
      'courier_name': 'Carlos Lima',
      'courier_phone': '(63) 90000-0000',
      'store_name': 'Coffee Shop Praça dos Girassóis',
      // 018 R5: emitente fictício da NFC-e de demonstração (nenhum dado de empresa real).
      'fiscal_company_name': 'Coffee Shop Demonstração Ltda',
      'fiscal_trade_name': 'Coffee Shop',
      'fiscal_cnpj': '99999999000191',
      'fiscal_ie': 'ISENTO-DEMONSTRAÇÃO',
      'fiscal_address': 'Praça dos Girassóis, s/n, Plano Diretor Sul, Palmas-TO, 77001-002',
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
      // 024: conta ADM (o papel é trocado logo abaixo); sem endereço, sem cupom de boas-vindas.
      (adminId, 'Admin Coffee', adminEmail, adminUsername, 'password', true, '2026-01-10T10:00:00Z'),
      // 030: a situação é trocada logo abaixo.
      ('u_cliente_analise', 'Cliente Em Análise', reviewEmail, reviewUsername, 'password', true, '2026-09-01T10:00:00Z'),
      ('u_cliente_bloqueado', 'Cliente Bloqueado', blockedEmail, blockedUsername, 'password', true, '2026-09-01T10:00:00Z'),
      // 028: o papel é trocado logo abaixo.
      (courierId, 'Carlos Lima', courierEmail, courierUsername, 'password', true, '2026-08-01T10:00:00Z'),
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
    await run("UPDATE users SET role = 'adm' WHERE id = @id", {'id': adminId});
    await run("UPDATE users SET role = 'entregador' WHERE id = @id", {'id': courierId});
    await run(
        "UPDATE users SET status = 'under_review', status_by = @adm, status_at = @at, review_note = @note WHERE id = @id",
        {'id': 'u_cliente_analise', 'adm': adminId, 'at': DateTime.utc(2026, 12, 1), 'note': 'Conta de demonstração da 030.'});
    await run(
        "UPDATE users SET status = 'suspended', status_reason = @reason, status_by = @adm, status_at = @at WHERE id = @id",
        {'id': 'u_cliente_bloqueado', 'reason': blockedReason, 'adm': adminId, 'at': DateTime.utc(2026, 12, 1)});
    for (final e in const [('google', 'demo-google-bia', 'u_bia'), ('apple', 'demo-apple-caio', 'u_caio')]) {
      await run('''
        INSERT INTO external_identities (provider, subject, user_id, created_at)
        VALUES (@p, @s, @u, '2026-06-01T10:00:00Z')''', {'p': e.$1, 's': e.$2, 'u': e.$3});
    }

    // Termos, Política e Créditos 1.0 (021-A) e o aceite das contas de demonstração.
    for (final d in [
      ('terms', LegalTexts.termsTitle, LegalTexts.terms),
      ('privacy', LegalTexts.privacyTitle, LegalTexts.privacy), // versão 2.0 (021-B)
      ('credits', LegalTexts.creditsTitle, LegalTexts.credits),
      ('cancellation', LegalTexts.cancellationTitle, LegalTexts.cancellation), // 017
    ]) {
      await run('''
        INSERT INTO legal_documents (type, version, title, body, changes_summary, effective_at)
        VALUES (@type, @version, @title, @body, @changes, @at)''', {
        'type': d.$1,
        'version': d.$1 == 'privacy' ? LegalTexts.privacyVersion : LegalTexts.version,
        'title': d.$2,
        'body': d.$3,
        'changes': d.$1 == 'privacy' ? LegalTexts.privacyChanges : null,
        'at': LegalTexts.effectiveAt,
      });
    }
    for (final a in const [
      ('u_1', 'register'),
      ('u_bia', 'google'),
      ('u_caio', 'apple'),
      ('u_davi', 'register'),
      (adminId, 'register'),
      ('u_cliente_analise', 'register'),
      ('u_cliente_bloqueado', 'register'),
      (courierId, 'register'),
    ]) {
      await run('''
        INSERT INTO legal_acceptances (id, user_id, terms_version, privacy_version, accepted_at, origin)
        VALUES (@id, @user, @v, @pv, @at, @origin)''', {
        'id': 'acc_${a.$1}',
        'user': a.$1,
        'v': LegalTexts.version,
        'pv': LegalTexts.privacyVersion, // 021-B: contas de demonstração já aceitaram a 2.0
        'at': LegalTexts.effectiveAt,
        'origin': a.$2,
      });
    }

    // Endereços reais de Palmas (014-A, CEPs conferidos no ViaCEP em 2026-12-02). Davi fica sem.
    for (final a in seedAddresses) {
      await run('''
        INSERT INTO addresses (user_id, cep, street, district, block, lot, complement, reference, city, state,
                               latitude, longitude, point_status, cep_source, updated_at)
        VALUES (@user, @cep, @street, @district, @block, @lot, NULL, NULL, 'Palmas', 'TO', @lat, @lng, 'pending', 'viacep', @at)''', {
        // 008 T008: pontos conferidos no OpenStreetMap em 2026-12-03 (ainda a confirmar pelo cliente, 014-B).
        'lat': SimulatedMapProvider.byCep[a.cep]?.lat,
        'lng': SimulatedMapProvider.byCep[a.cep]?.lng,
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

    // Grãos (006 data-model, "Grãos").
    for (final b in _beans) {
      await run('''
        INSERT INTO beans (id, name, origin, roast, illustration) VALUES (@id, @name, @origin, @roast, @art)''',
          {'id': b.$1, 'name': b.$2, 'origin': b.$3, 'roast': b.$4, 'art': b.$5});
    }
    final beanNames = {for (final b in _beans) b.$1: b.$2};

    TypedValue index(double? v) => TypedValue(Type.numeric, v?.toString());
    for (var i = 0; i < _products.length; i++) {
      final p = _products[i];
      await run('''
        INSERT INTO products (id, category_id, name, subtitle, description, image_url, features, is_available,
                              position, bean_id, bitterness, sweetness, acidity, body, search_name, search_text)
        VALUES (@id, @cat, @name, @sub, @desc, @img, @features, @available, @pos, @bean,
                @bitter, @sweet, @acid, @body, @sname, @stext)''', {
        'id': p.id,
        'cat': p.category,
        'name': p.name,
        'sub': p.subtitle,
        'desc': p.description,
        'img': p.image,
        'features': TypedValue(Type.textArray, p.features),
        'available': p.available,
        'pos': i,
        'bean': p.bean,
        'bitter': index(p.profile.$1),
        'sweet': index(p.profile.$2),
        'acid': index(p.profile.$3),
        'body': index(p.profile.$4),
        // Colunas da busca (031), normalizadas em Dart.
        'sname': SearchText.normalize(p.name),
        'stext': SearchText.normalize('${p.name} ${p.subtitle} ${p.description} ${beanNames[p.bean] ?? ''}'),
      });
      for (final size in [('S', p.prices.$1, 150), ('M', p.prices.$2, 250), ('L', p.prices.$3, 350)]) {
        await run('INSERT INTO product_sizes (product_id, code, price, ml) VALUES (@id, @code, @price, @ml)', {
          'id': p.id,
          'code': size.$1,
          'price': TypedValue(Type.numeric, centsText(size.$2)),
          'ml': size.$3,
        });
      }
    }

    // Cenários do pagamento simulado (007 research R4; docs/SIMULACOES.md). Os demais são comuns.
    for (final s in const {
      'p_caffe_mocha': 'always_approve',
      'p_americano': 'always_approve',
      'p_mocha_fusi': 'always_decline',
      'p_caffe_panna': 'refund_after_approval',
    }.entries) {
      await run('UPDATE products SET payment_scenario = @s WHERE id = @id', {'s': s.value, 'id': s.key});
    }

    // Personalização (023 data-model): açúcar e leite, adicionais e quais cafés aceitam cada um.
    for (var i = 0; i < customizationOptions.length; i++) {
      final o = customizationOptions[i];
      await run('''
        INSERT INTO customization_options (id, group_code, label, summary_label, price, is_default, position)
        VALUES (@id, @group, @label, @summary, @price, @default, @pos)''', {
        'id': o.id,
        'group': o.group,
        'label': o.label,
        'summary': o.summary,
        'price': TypedValue(Type.numeric, centsText(o.cents)),
        'default': o.isDefault,
        'pos': i,
      });
    }
    for (var i = 0; i < extras.length; i++) {
      final e = extras[i];
      await run('''
        INSERT INTO extras (id, name, short_singular, short_plural, price, max_quantity, position)
        VALUES (@id, @name, @one, @many, @price, @max, @pos)''', {
        'id': e.id,
        'name': e.name,
        'one': e.one,
        'many': e.many,
        'price': TypedValue(Type.numeric, centsText(e.cents)),
        'max': e.max,
        'pos': i,
      });
    }
    for (final p in _products) {
      await run('UPDATE products SET has_milk = @milk WHERE id = @id', {'milk': withMilk.contains(p.id), 'id': p.id});
      for (final e in extras) {
        if (extrasLeftOut[p.id]?.contains(e.id) ?? false) continue;
        await run('INSERT INTO product_extras (product_id, extra_id) VALUES (@p, @e)', {'p': p.id, 'e': e.id});
      }
    }
    // 025: situação do produto e custos de demonstração (35 % do tamanho, 30 % do adicional).
    await run("UPDATE products SET status = CASE WHEN is_available THEN 'active' ELSE 'unavailable' END", const {});
    await run('UPDATE product_sizes SET cost = round(price * 0.35, 2)', const {});
    await run('UPDATE extras SET cost = round(price * 0.30, 2)', const {});

    // Cartão salvo da Ana (007 D-B): só bandeira, 4 últimos, nome e validade.
    await run('''
      INSERT INTO saved_cards (id, user_id, brand, last4, holder_name, expiry_month, expiry_year, created_at)
      VALUES ('card_ana', 'u_1', 'visa', '4242', 'ANA SOUZA', 12, 2030, '2026-11-01T10:00:00Z')''', {});

    await _applyReviewers(run, passwordHash);

    // Histórico da Ana: ord_1001 (entrega) e ord_1002 (retirada), ambos entregues.
    await run('''
      INSERT INTO orders (id, user_id, status, delivery_type, address_title, address_line, payment_method,
                          subtotal, delivery_fee_original, delivery_fee, discount, discount_label, total,
                          estimated_minutes, courier_name, courier_phone, created_at)
      VALUES ('ord_1001', 'u_1', 'completed', 'deliver', 'Casa',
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
      VALUES ('ord_1002', 'u_1', 'completed', 'pick_up', 'debit',
              9.90, 0, 0, 0, NULL, 9.90, 0, '2026-11-25T09:10:00Z')''', {});
    await run('''
      INSERT INTO order_items (order_id, line, product_id, name, size, quantity, unit_price)
      VALUES ('ord_1002', 1, 'p_americano', 'Americano', 'M', 1, 9.90)''', {});

    // 024 FR-009: pedidos do dia para os índices do Painel de ADM, de clientes de demonstração que
    // não entram no app (não mexem no histórico da Ana, Bia e Caio). Datas relativas ao seed.
    for (final o in const [
      ('ord_0951', 'u_r1', 'preparing', 'pick_up', 'credit', 'p_caffe_mocha', 'Caffe Mocha', 1490, 2, 15),
      ('ord_0952', 'u_r2', 'placed', 'pick_up', 'pix', 'p_americano', 'Americano', 990, 1, 10),
      ('ord_0953', 'u_r3', 'ready_for_pickup', 'pick_up', 'debit', 'p_flat_white', 'Flat White', 1290, 1, 5),
    ]) {
      final total = TypedValue(Type.numeric, centsText(o.$8 * o.$9));
      await run('''
        INSERT INTO orders (id, user_id, status, delivery_type, payment_method, subtotal, delivery_fee_original,
                            delivery_fee, discount, discount_label, total, estimated_minutes, created_at)
        VALUES (@id, @user, @status, @type, @pay, @total, 0, 0, 0, NULL, @total, 5,
                now() - make_interval(mins => @mins))''', {
        'id': o.$1,
        'user': o.$2,
        'status': o.$3,
        'type': o.$4,
        'pay': o.$5,
        'total': total,
        'mins': o.$10,
      });
      await run('''
        INSERT INTO order_items (order_id, line, product_id, name, size, quantity, unit_price)
        VALUES (@id, 1, @product, @name, 'M', @qty, @price)''', {
        'id': o.$1,
        'product': o.$6,
        'name': o.$7,
        'qty': o.$9,
        'price': TypedValue(Type.numeric, centsText(o.$8)),
      });
    }

    // 028: dois pedidos de entrega esperando o entregador, de clientes de demonstração que não entram
    // no app (Pedro no Taquaralto e Luana no Plano
    // Diretor Sul, nos endereços da Bia e do Caio), para a lista "Disponíveis" do painel do entregador.
    for (final o in const [
      ('ord_0961', 'u_r4', 'p_caffe_mocha', 'Caffe Mocha', 1490, 2, 12, 'u_bia'),
      ('ord_0962', 'u_r5', 'p_americano', 'Americano', 990, 1, 6, 'u_caio'),
    ]) {
      final a = seedAddresses.firstWhere((x) => x.userId == o.$8);
      final point = SimulatedMapProvider.byCep[a.cep]!;
      final subtotal = o.$5 * o.$6;
      await run('''
        INSERT INTO orders (id, user_id, status, delivery_type, address_title, address_line, payment_method, subtotal,
                            delivery_fee_original, delivery_fee, discount, discount_label, total, estimated_minutes,
                            courier_name, courier_phone, created_at, dest_lat, dest_lng, address_district)
        VALUES (@id, @user, 'awaiting_courier', 'deliver', 'Casa', @line, 'pix', @sub, 7.00, 5.00, 2.00, '1 desconto aplicado', @total, 15,
                NULL, NULL, now() - make_interval(mins => @mins), @lat, @lng, @district)''', {
        'id': o.$1,
        'user': o.$2,
        'line': a.formatted,
        'sub': TypedValue(Type.numeric, centsText(subtotal)),
        'total': TypedValue(Type.numeric, centsText(subtotal + 500)),
        'mins': o.$7,
        'lat': point.lat,
        'lng': point.lng,
        'district': a.district,
      });
      await run('''
        INSERT INTO order_items (order_id, line, product_id, name, size, quantity, unit_price)
        VALUES (@id, 1, @product, @name, 'M', @qty, @price)''', {
        'id': o.$1,
        'product': o.$3,
        'name': o.$4,
        'qty': o.$6,
        'price': TypedValue(Type.numeric, centsText(o.$5)),
      });
    }

    // Pedidos do seed já pagos: uma tentativa aprovada para cada (007 data-model, "Seed").
    await run('''
      INSERT INTO payment_attempts (id, order_id, method, amount, status, reason, card_brand, card_last4,
                                    created_at, decided_at)
      SELECT 'pay_' || id, id, payment_method, total, 'approved', NULL, NULL, NULL, created_at, created_at
        FROM orders''', {});
    await run("UPDATE orders SET payment_attempt_id = 'pay_' || id", {});

    // 027: custo do momento da compra (o do tamanho no seed) e o bairro dos pedidos de entrega.
    await run('''
      UPDATE order_items i SET unit_cost = s.cost FROM product_sizes s
       WHERE s.product_id = i.product_id AND s.code = i.size AND i.unit_cost = 0''', {});
    await run('''
      UPDATE orders o SET address_district = a.district FROM addresses a
       WHERE a.user_id = o.user_id AND o.delivery_type = 'deliver' ''', {});

    // O próximo pedido continua depois do histórico do seed: ord_1003.
    await run("SELECT setval('order_seq', 1002, true)", {});

    await _applyCoupons(run);
  }

  /// Cupons de demonstração (022-A FR-013), um por caso; datas relativas ao momento do seed.
  static const coupons = [
    // (id, código, tipo, valor, mínimo, início, fim, público, primeiro pedido, regra)
    ('cp_cafe10', 'CAFE10', 'percent', 10, 20, "now() - interval '30 days'", "now() + interval '365 days'", true, false,
        '10% nos produtos em pedidos a partir de R\$ 20,00'),
    ('cp_menos5', 'MENOS5', 'fixed', 5, null, "now() - interval '30 days'", "now() + interval '365 days'", true, false,
        'R\$ 5,00 de desconto nos produtos'),
    ('cp_leve2', 'LEVE2', 'percent', 50, null, "now() - interval '30 days'", "now() + interval '365 days'", true, false,
        '50% no Caffe Mocha e no Flat White'),
    ('cp_vencido', 'VENCIDO', 'percent', 15, null, "now() - interval '30 days'", "now() - interval '1 day'", true, false,
        '15% nos produtos (terminou ontem)'),
    ('cp_embreve', 'EMBREVE', 'percent', 15, null, "now() + interval '7 days'", "now() + interval '60 days'", true, false,
        '15% nos produtos (começa daqui a 7 dias)'),
    ('cp_bemvindo10', 'BEMVINDO10', 'percent', 10, null, "now() - interval '30 days'", "'2099-12-31T23:59:59Z'", false, true,
        '10% no primeiro pedido'),
  ];

  /// Cafés da promoção "Leve 2, pague 1" (confirmado pelo dono, 2026-12-03).
  static const leve2Products = ['p_caffe_mocha', 'p_flat_white'];

  /// Contas sem pedidos que recebem o `BEMVINDO10` (R8); a Ana não (já tem pedidos).
  static const welcomeUsers = ['u_bia', 'u_caio', 'u_davi'];

  Future<void> _applyCoupons(Future<void> Function(String sql, Map<String, Object?> params) run) async {
    for (final c in coupons) {
      await run('''
        INSERT INTO coupons (id, code, kind, value, min_products_total, starts_at, ends_at, is_public, first_order_only, rule_text)
        VALUES (@id, @code, @kind, @value, @min, ${c.$6}, ${c.$7}, @public, @first, @rule)''', {
        'id': c.$1,
        'code': c.$2,
        'kind': c.$3,
        'value': '${c.$4}',
        'min': c.$5 == null ? null : '${c.$5}',
        'public': c.$8,
        'first': c.$9,
        'rule': c.$10,
      });
    }
    for (final p in leve2Products) {
      await run("INSERT INTO coupon_products (coupon_id, product_id) VALUES ('cp_leve2', @p)", {'p': p});
    }
    // Promoções ativas: a do banner (destaque 0) e a do CAFE10.
    await run('''
      UPDATE promotions SET coupon_id = 'cp_leve2', rule_text = '50% no Caffe Mocha e no Flat White com o cupom LEVE2',
             starts_at = now() - interval '30 days', ends_at = now() + interval '365 days'
       WHERE id = 'promo_bogo' ''', {});
    await run('''
      INSERT INTO promotions (id, tag, title, image_url, position, coupon_id, rule_text, starts_at, ends_at)
      VALUES ('promo_cafe10', 'Cupom', '10% para o seu café', NULL, 1, 'cp_cafe10',
              '10% nos produtos em pedidos a partir de R\$ 20,00 com o cupom CAFE10',
              now() - interval '30 days', now() + interval '365 days')''', {});
    for (final u in welcomeUsers) {
      await run('''
        INSERT INTO account_coupons (user_id, coupon_id, origin, status, expires_at, created_at)
        VALUES (@u, 'cp_bemvindo10', 'welcome', 'available', now() + interval '30 days', now())''', {'u': u});
    }
    // 025 R4: o CAFE10 já foi usado por um cliente de demonstração (pedido de hoje), então aparece
    // travado no Painel de ADM (só encurtar a validade e mudar o texto).
    await run('''
      INSERT INTO account_coupons (user_id, coupon_id, origin, status, uses, used_order_id, used_at, created_at)
      VALUES ('u_r1', 'cp_cafe10', 'applied', 'used', 1, 'ord_0951', now(), now())''', {});
  }

  /// 1490 → "14.90".
  /// Açúcar e leite (023): id, grupo, rótulo, rótulo no resumo, preço em centavos, padrão.
  static const customizationOptions = <({String id, String group, String label, String summary, int cents, bool isDefault})>[
    (id: 'sugar_none', group: 'sugar', label: 'Sem açúcar', summary: 'Sem açúcar', cents: 0, isDefault: false),
    (id: 'sugar_less', group: 'sugar', label: 'Pouco', summary: 'Pouco açúcar', cents: 0, isDefault: false),
    (id: 'sugar_normal', group: 'sugar', label: 'Normal', summary: 'Açúcar normal', cents: 0, isDefault: true),
    (id: 'sugar_more', group: 'sugar', label: 'Muito', summary: 'Muito açúcar', cents: 0, isDefault: false),
    (id: 'sugar_sweetener', group: 'sugar', label: 'Adoçante', summary: 'Adoçante', cents: 0, isDefault: false),
    (id: 'milk_whole', group: 'milk', label: 'Integral', summary: 'Leite integral', cents: 0, isDefault: true),
    (id: 'milk_skim', group: 'milk', label: 'Desnatado', summary: 'Desnatado', cents: 0, isDefault: false),
    (id: 'milk_lactose_free', group: 'milk', label: 'Sem lactose', summary: 'Sem lactose', cents: 0, isDefault: false),
    (id: 'milk_oat', group: 'milk', label: 'Aveia', summary: 'Aveia', cents: 200, isDefault: false),
    (id: 'milk_almond', group: 'milk', label: 'Amêndoa', summary: 'Amêndoa', cents: 200, isDefault: false),
  ];

  /// Adicionais (023): id, nome, resumo no singular e no plural, preço em centavos e limite.
  static const extras = <({String id, String name, String one, String many, int cents, int max})>[
    (id: 'extra_shot', name: 'Dose extra de espresso', one: '+1 dose', many: '+{n} doses', cents: 300, max: 2),
    (id: 'extra_whipped', name: 'Chantilly', one: '+1 chantilly', many: '+{n} chantilly', cents: 250, max: 1),
    (id: 'extra_caramel', name: 'Calda de caramelo', one: '+1 caramelo', many: '+{n} caramelo', cents: 200, max: 2),
    (id: 'extra_chocolate', name: 'Calda de chocolate', one: '+1 chocolate', many: '+{n} chocolate', cents: 200, max: 2),
    (id: 'extra_cinnamon', name: 'Canela', one: '+1 canela', many: '+{n} canela', cents: 50, max: 1),
  ];

  /// Cafés com leite (023); os demais não têm a seção Leite.
  static const withMilk = {'p_caffe_mocha', 'p_flat_white', 'p_caramel_machiato', 'p_iced_latte', 'p_mocha_fusi'};

  /// Adicionais que um café não aceita (Americano: só dose e canela; Caffe Panna já vem com chantilly).
  static const extrasLeftOut = {
    'p_americano': {'extra_whipped', 'extra_caramel', 'extra_chocolate'},
    'p_caffe_panna': {'extra_whipped'},
  };

  static String centsText(int cents) => '${cents ~/ 100}.${(cents % 100).toString().padLeft(2, '0')}';

  static const _beans = [
    ('bean_cerrado', 'Arábica Cerrado Mineiro', 'Cerrado Mineiro (MG)', 'medium', 'bag_classic'),
    ('bean_sul_minas', 'Arábica Sul de Minas', 'Sul de Minas (MG)', 'light', 'bag_light'),
    ('bean_mogiana', 'Bourbon Amarelo', 'Alta Mogiana (SP)', 'medium', 'bag_classic'),
    ('bean_conilon', 'Conilon Capixaba', 'Espírito Santo', 'dark', 'bag_dark'),
    ('bean_chapada', 'Arábica Chapada Diamantina', 'Chapada Diamantina (BA)', 'medium', 'bag_light'),
  ];

  static const _products = [
    _P('p_caffe_mocha', 'latte', 'Caffe Mocha', 'Espuma cremosa',
        'Espresso com chocolate e leite vaporizado, coberto por uma espuma cremosa e acabamento em latte art.',
        'assets/images/coffee_1.png', (1290, 1490, 1790), ['fast_delivery', 'quality_bean', 'extra_milk'], true,
        'bean_cerrado', (3.5, 3.0, 1.0, 4.5)),
    _P('p_flat_white', 'latte', 'Flat White', 'Espresso',
        'Espresso duplo com uma fina camada de leite vaporizado e microespuma aveludada.',
        'assets/images/coffee_2.png', (1090, 1290, 1590), ['fast_delivery', 'quality_bean'], true,
        'bean_sul_minas', (3.0, 1.5, 2.0, 3.5)),
    _P('p_mocha_fusi', 'machiato', 'Mocha Fusi', 'Gelado ou quente',
        'Fusão de espresso, chocolate meio amargo e leite, servido quente ou gelado.',
        'assets/images/coffee_3.png', (1690, 1890, 2190), ['quality_bean', 'extra_milk'], true,
        'bean_mogiana', (4.0, 2.5, 1.0, 4.0)),
    _P('p_caffe_panna', 'americano', 'Caffe Panna', 'Com chantilly',
        'Espresso coberto com chantilly fresco — doce, intenso e cremoso.',
        'assets/images/coffee_4.png', (1390, 1590, 1890), ['fast_delivery', 'extra_milk'], true,
        'bean_conilon', (4.5, 3.5, 0.5, 4.0)),
    _P('p_caramel_machiato', 'machiato', 'Caramel Machiato', 'Calda de caramelo',
        'Leite vaporizado com baunilha, marcado com espresso e finalizado com calda de caramelo.',
        'assets/images/coffee_1.png', (1390, 1590, 1890), ['quality_bean', 'extra_milk'], true,
        'bean_chapada', (2.0, 4.5, 1.5, 3.0)),
    _P('p_americano', 'americano', 'Americano', 'Café longo',
        'Espresso diluído em água quente: encorpado, aromático e sem leite.',
        'assets/images/coffee_2.png', (790, 990, 1290), ['fast_delivery', 'quality_bean'], true,
        'bean_conilon', (4.0, 0.0, 2.5, 3.0)),
    _P('p_iced_latte', 'latte', 'Iced Latte', 'Com leite de aveia',
        'Espresso sobre gelo com leite de aveia cremoso.',
        'assets/images/coffee_3.png', (1190, 1390, 1690), ['extra_milk'], false,
        'bean_sul_minas', (2.5, 2.0, null, 2.5)),
  ];

  /// Clientes de demonstração das avaliações (006 research R3): não entram no app (o hash é
  /// inválido, então nenhuma senha confere), com pedidos entregues e as avaliações do que compraram.
  static const _reviewers = [
    ('u_r1', 'Carla Mendes', 'carla.demo'),
    ('u_r2', 'João Pereira', 'joao.demo'),
    ('u_r3', 'Marina Rocha', 'marina.demo'),
    ('u_r4', 'Pedro Alves', 'pedro.demo'),
    ('u_r5', 'Luana Costa', 'luana.demo'),
  ];

  /// (pedido, conta, data, [(café, nome, tamanho, quantidade, centavos)]) — retirada, entregues.
  static const _reviewerOrders = [
    ('ord_0901', 'u_r1', '2026-11-05T14:00:00Z', [
      ('p_caffe_mocha', 'Caffe Mocha', 'M', 2, 1490),
      ('p_flat_white', 'Flat White', 'M', 1, 1290),
    ]),
    ('ord_0902', 'u_r1', '2026-11-08T16:00:00Z', [
      ('p_caramel_machiato', 'Caramel Machiato', 'M', 1, 1590),
      ('p_caffe_panna', 'Caffe Panna', 'M', 1, 1590),
    ]),
    ('ord_0903', 'u_r2', '2026-11-06T09:30:00Z', [
      ('p_caffe_mocha', 'Caffe Mocha', 'L', 1, 1790),
      ('p_americano', 'Americano', 'M', 2, 990),
      ('p_flat_white', 'Flat White', 'M', 1, 1290),
    ]),
    ('ord_0904', 'u_r3', '2026-11-07T17:15:00Z', [
      ('p_mocha_fusi', 'Mocha Fusi', 'M', 1, 1890),
      ('p_caffe_panna', 'Caffe Panna', 'S', 1, 1390),
      ('p_caffe_mocha', 'Caffe Mocha', 'M', 1, 1490),
      ('p_caramel_machiato', 'Caramel Machiato', 'M', 1, 1590),
    ]),
    ('ord_0905', 'u_r4', '2026-11-09T10:45:00Z', [
      ('p_flat_white', 'Flat White', 'M', 2, 1290),
      ('p_caramel_machiato', 'Caramel Machiato', 'L', 1, 1890),
      ('p_mocha_fusi', 'Mocha Fusi', 'M', 1, 1890),
      ('p_americano', 'Americano', 'L', 1, 1290),
    ]),
    ('ord_0906', 'u_r5', '2026-11-09T19:20:00Z', [
      ('p_caffe_panna', 'Caffe Panna', 'M', 1, 1590),
      ('p_mocha_fusi', 'Mocha Fusi', 'L', 1, 2190),
      ('p_caffe_mocha', 'Caffe Mocha', 'S', 1, 1290),
      ('p_americano', 'Americano', 'M', 1, 990),
    ]),
  ];

  /// Avaliações do seed (006 data-model, "Avaliações"): as mesmas do simulador.
  static const _reviews = <(String, String, String, int, String?, String)>[
    ('rv_mocha_1', 'p_caffe_mocha', 'u_r1', 5, 'Equilibrado e cremoso, perfeito pro fim de tarde.', '2026-11-12T18:00:00Z'),
    ('rv_mocha_2', 'p_caffe_mocha', 'u_r2', 4, 'Gostei, mas pediria menos doce.', '2026-11-15T10:00:00Z'),
    ('rv_mocha_3', 'p_caffe_mocha', 'u_r3', 5, null, '2026-11-20T21:00:00Z'),
    ('rv_mocha_4', 'p_caffe_mocha', 'u_r5', 5, 'O chocolate não esconde o café.', '2026-11-28T18:00:00Z'),
    ('rv_flat_1', 'p_flat_white', 'u_r1', 4, 'Leite na medida certa.', '2026-11-13T16:30:00Z'),
    ('rv_flat_2', 'p_flat_white', 'u_r2', 4, null, '2026-11-16T09:00:00Z'),
    ('rv_flat_3', 'p_flat_white', 'u_r4', 5, 'Meu preferido para trabalhar.', '2026-11-22T08:15:00Z'),
    ('rv_fusi_1', 'p_mocha_fusi', 'u_r3', 5, 'Gelado é outra coisa.', '2026-11-14T15:00:00Z'),
    ('rv_fusi_2', 'p_mocha_fusi', 'u_r4', 4, 'Forte, do jeito que eu gosto.', '2026-11-19T11:40:00Z'),
    ('rv_fusi_3', 'p_mocha_fusi', 'u_r5', 4, null, '2026-11-25T20:10:00Z'),
    ('rv_panna_1', 'p_caffe_panna', 'u_r1', 3, 'Doce demais para mim.', '2026-11-10T17:00:00Z'),
    ('rv_panna_2', 'p_caffe_panna', 'u_r3', 4, 'Doce e intenso.', '2026-11-17T19:30:00Z'),
    ('rv_panna_3', 'p_caffe_panna', 'u_r5', 5, 'O chantilly é fresco mesmo.', '2026-11-26T16:45:00Z'),
    ('rv_caramel_1', 'p_caramel_machiato', 'u_r1', 5, 'Calda de caramelo no ponto.', '2026-11-11T18:20:00Z'),
    ('rv_caramel_2', 'p_caramel_machiato', 'u_r4', 4, 'Calda boa, sem exagero.', '2026-11-21T10:05:00Z'),
    ('rv_caramel_3', 'p_caramel_machiato', 'u_r3', 5, null, '2026-11-24T22:00:00Z'),
    ('rv_americano_1', 'p_americano', 'u_r2', 4, 'Encorpado e honesto.', '2026-11-18T07:50:00Z'),
    ('rv_americano_2', 'p_americano', 'u_r4', 3, 'Um pouco aguado no G.', '2026-11-23T13:25:00Z'),
    ('rv_americano_3', 'p_americano', 'u_r5', 5, 'Clássico.', '2026-11-27T09:35:00Z'),
  ];

  Future<void> _applyReviewers(
      Future<void> Function(String sql, Map<String, Object?> params) run, String passwordHash) async {
    for (final u in _reviewers) {
      await run('''
        INSERT INTO users (id, name, email, username, password_hash, role, avatar_url, member_since,
                           provider, email_confirmed_at)
        VALUES (@id, @name, @email, @username, '!sem-login', 'cliente', NULL, '2026-10-01T10:00:00Z',
                'password', '2026-10-01T10:00:00Z')''', {
        'id': u.$1,
        'name': u.$2,
        'email': '${u.$3}@coffee.dev',
        'username': u.$3,
      });
      await run('''
        INSERT INTO legal_acceptances (id, user_id, terms_version, privacy_version, accepted_at, origin)
        VALUES (@id, @user, @v, @v, @at, 'register')''',
          {'id': 'acc_${u.$1}', 'user': u.$1, 'v': LegalTexts.version, 'at': LegalTexts.effectiveAt});
    }
    for (final o in _reviewerOrders) {
      final subtotal = o.$4.fold<int>(0, (a, i) => a + i.$4 * i.$5);
      await run('''
        INSERT INTO orders (id, user_id, status, delivery_type, payment_method, subtotal, delivery_fee_original,
                            delivery_fee, discount, discount_label, total, estimated_minutes, created_at)
        VALUES (@id, @user, 'completed', 'pick_up', 'debit', @sub, 0, 0, 0, NULL, @sub, 0, @at)''', {
        'id': o.$1,
        'user': o.$2,
        'sub': TypedValue(Type.numeric, centsText(subtotal)),
        'at': DateTime.parse(o.$3),
      });
      for (final (line, item) in o.$4.indexed) {
        await run('''
          INSERT INTO order_items (order_id, line, product_id, name, size, quantity, unit_price)
          VALUES (@order, @line, @product, @name, @size, @qty, @price)''', {
          'order': o.$1,
          'line': line + 1,
          'product': item.$1,
          'name': item.$2,
          'size': item.$3,
          'qty': item.$4,
          'price': TypedValue(Type.numeric, centsText(item.$5)),
        });
      }
    }
    for (final r in _reviews) {
      await run('''
        INSERT INTO product_reviews (id, product_id, user_id, rating, comment, created_at, updated_at)
        VALUES (@id, @product, @user, @rating, @comment, @at, @at)''', {
        'id': r.$1,
        'product': r.$2,
        'user': r.$3,
        'rating': r.$4,
        'comment': TypedValue(Type.text, r.$5),
        'at': DateTime.parse(r.$6),
      });
    }
  }
}

class _P {
  const _P(this.id, this.category, this.name, this.subtitle, this.description, this.image, this.prices,
      this.features, this.available, this.bean, this.profile);
  final String id;
  final String category;
  final String name;
  final String subtitle;
  final String description;
  final String image;
  final (int, int, int) prices;
  final List<String> features;
  final bool available;
  final String bean;

  /// Amargor, doçura, acidez e corpo; `null` = índice ausente.
  final (double?, double?, double?, double?) profile;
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

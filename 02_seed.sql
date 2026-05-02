-- ============================================================
-- FILE: sql/seed/02_seed.sql
-- SAMPLE DATA — Nigerian multi-vendor marketplace
-- ============================================================

-- CATEGORIES (hierarchy)
INSERT INTO categories (category_name, slug, parent_id) VALUES
('Electronics',     'electronics',   NULL),
('Phone & Tablets', 'phone-tablets', 1),
('Laptops',         'laptops',       1),
('Accessories',     'accessories',   1),
('Fashion',         'fashion',       NULL),
('Mens Clothing',   'mens-clothing', 5),
('Womens Clothing', 'womens-clothing',5),
('Shoes',           'shoes',         5),
('Home & Kitchen',  'home-kitchen',  NULL),
('Appliances',      'appliances',    9),
('Furniture',       'furniture',     9),
('Books',           'books',         NULL);

-- VENDORS
INSERT INTO vendors (company_name, owner_name, contact_email, contact_phone, comission_rate, rating, is_verified) VALUES
('Techgates NG',     'Emeka Eze',    'emeka@techgadgets.ng', '08011110001', 8.0,  4.7, TRUE),
('FashionHub Lagos', 'Amara Obi',    'amara@fashionhub.ng',  '08022220002', 10.0, 4.5, TRUE),
('Bookworld Nigeria','Chidi Nwosu',  'chidi@bookworld.ng',   '08033330003', 6.0,  4.8, TRUE),
('HomeDecor Pro',    'Ngozi Okafor', 'ngozi@homedecor.ng',   '08044440004', 9.0,  4.2, TRUE),
('GadgetKing',       'Bola Adewale', 'bola@gadgetking.ng',   '08055550005', 8.5,  4.6, TRUE),
('StyleQueen',       'Temi Adeyemi', 'temi@stylequeen.ng',   '08066660006', 10.0, 4.3, FALSE);

-- CUSTOMERS
INSERT INTO customers (full_name, email, phone_number, city, state, loyalty_points) VALUES
('Kola Martins',       'kola@email.com',   '09011110001', 'Lagos', 'Lagos', 250),
('Ngozi Eze',          'ngozi@email.com',  '09022220002', 'Abuja', 'FCT',   180),
('Chidi Nwosu',        'chidi@email.com',  '09033330003', 'Enugu', 'Enugu', 420),
('Amara Obi',          'amara@email.com',  '09044440004', 'Ibadan','Oyo',    90),
('Bola Adewale',       'bola@email.com',   '09055550005', 'Lagos', 'Lagos', 600),
('Temi Adeyemi',       'temi@email.com',   '09066660006', 'Kano',  'Kano',   30),
('Chioma Nwachukwu',   'chioma@email.com', '09077770007', 'Owerri','Imo',   310);

-- PRODUCTS
INSERT INTO products (vendor_id, category_id, product_name, base_price) VALUES
(1, 2,  'iPhone 15 Pro',              900000),
(1, 2,  'Samsung Galaxy S24',         750000),
(1, 3,  'HP Spectre x360',            850000),
(5, 2,  'Tecno Phantom X2',           350000),
(5, 4,  'USB-C Fast Charger 65W',       8500),
(2, 6,  'Mens Agbada Set',             35000),
(2, 7,  'Ankara Maxi Dress',           18500),
(6, 8,  'Designer Leather Sneakers',   45000),
(3, 12, 'Clean Code by Robert Martin',  6500),
(3, 12, 'SQL Performance Explained',    5800),
(4, 11, 'Ergonomic Office Chair',      85000),
(4, 10, 'Blueray Air Fryer',           95000);

-- PRODUCT VARIANTS
INSERT INTO product_variants (product_id, size, color, sku, price, stock_quantity, weight_kg) VALUES
(1,  '256GB', 'Space Black',   'IP15P-256-BLK',  900000,  8, 0.19),
(1,  '256GB', 'Natural Ti',    'IP15P-256-TIT',  920000,  5, 0.19),
(2,  '256GB', 'Phantom Black', 'SGS24-256-BLK',  750000, 12, 0.17),
(3,  '16GB',  'Silver',        'HP-SPX-16-SIL',  850000,  4, 1.34),
(4,  '256GB', 'Midnight Black','TCN-PX2-BLK',    350000, 20, 0.21),
(5,  NULL,    'White',         'USB65W-WHT',        8500, 80, 0.09),
(6,  'XL',    'Gold/Navy',     'AGBADA-XL-GN',    35000, 15, 0.60),
(7,  'M',     'Purple',        'ANKARA-M-PUR',    18500, 25, 0.30),
(8,  '43',    'White',         'LSNKR-43-WHT',    45000, 10, 0.90),
(9,  NULL,    NULL,            'BOOK-CC-001',      6500,100, 0.40),
(10, NULL,    NULL,            'BOOK-SQL-001',     5800, 80, 0.35),
(11, NULL,    'Black',         'CHAIR-ERG-BLK',   85000,  6,12.00),
(12, NULL,    'Silver',        'AIRFRYER-SLV',    95000,  3, 8.50);

-- ORDERS
INSERT INTO orders (customer_id, status, total_amount, shipping_fee, delivery_address, delivery_city) VALUES
(1, 'Delivered',  908500, 2500, '15 Admiralty Way, Lekki Phase 1', 'Lagos'),
(2, 'Delivered',  756500, 3000, 'Plot 22 Wuse 2, Abuja',           'Abuja'),
(3, 'Shipped',    855800, 2500, '5 Oguta Road, Onitsha',           'Anambra'),
(4, 'Delivered',   53500, 1500, '12 Ring Road, Ibadan',            'Ibadan'),
(5, 'Delivered',   12300, 1000, '4 Allen Ave, Ikeja',              'Lagos'),
(1, 'Processing',  91000, 2000, '15 Admiralty Way, Lekki Phase 1', 'Lagos'),
(6, 'Pending',    355000, 4000, '17 Kano City Road, Kano',         'Kano'),
(7, 'Delivered',   95000, 2500, '9 Aba Road, Owerri',              'Imo'),
(5, 'Cancelled',   18500, 1500, '4 Allen Ave, Ikeja',              'Lagos'),
(3, 'Delivered',   90800, 2500, '5 Oguta Road, Onitsha',           'Anambra');

-- ORDER ITEMS
INSERT INTO order_items (order_id, vendor_id, variant_id, quantity, unit_price, commission_pct, item_status) VALUES
(1,  1, 1,  1, 900000, 8.0, 'Delivered'),
(1,  5, 6,  1,   8500, 8.5, 'Delivered'),
(2,  1, 3,  1, 750000, 8.0, 'Delivered'),
(2,  3, 10, 1,   5800, 6.0, 'Delivered'),
(3,  1, 4,  1, 850000, 8.0, 'Shipped'),
(3,  3, 9,  1,   6500, 6.0, 'Shipped'),
(4,  2, 7,  1,  18500,10.0, 'Delivered'),
(4,  2, 8,  1,  45000,10.0, 'Delivered'),
(5,  3, 9,  1,   6500, 6.0, 'Delivered'),
(5,  3, 10, 1,   5800, 6.0, 'Delivered'),
(6,  4, 11, 1,  85000, 9.0, 'Processing'),
(7,  1, 5,  1, 350000, 8.5, 'Pending'),
(8,  4, 12, 1,  95000, 9.0, 'Delivered'),
(9,  2, 8,  1,  18500,10.0, 'Refunded'),
(10, 1, 1,  1, 900000, 8.0, 'Delivered'),
(10, 5, 6,  1,   8500, 8.5, 'Delivered');

-- PAYMENTS
INSERT INTO payments VALUES
(DEFAULT, 1,  NOW() - INTERVAL '20 days', 'Card',     908500, 'PAY-K001-20260110', 'Success'),
(DEFAULT, 2,  NOW() - INTERVAL '18 days', 'Transfer', 756500, 'PAY-K002-20260112', 'Success'),
(DEFAULT, 4,  NOW() - INTERVAL '10 days', 'Wallet',    53500, 'PAY-K004-20260120', 'Success'),
(DEFAULT, 5,  NOW() - INTERVAL '8 days',  'Card',      12300, 'PAY-K005-20260122', 'Success'),
(DEFAULT, 8,  NOW() - INTERVAL '5 days',  'Transfer',  95000, 'PAY-K008-20260125', 'Success'),
(DEFAULT, 10, NOW() - INTERVAL '3 days',  'Card',      90800, 'PAY-K010-20260127', 'Success');

-- REVIEWS (verified purchase only)
INSERT INTO reviews (item_id, customer_id, rating, review_text, comment) VALUES
(1,  1, 5, 'Excellent phone!',   'Delivered fast, original product, very happy.'),
(2,  1, 4, 'Good charger',       'Works great, charges super fast. Recommended.'),
(3,  2, 5, 'Best Samsung ever',  'Screen quality is incredible. Delivery was prompt.'),
(4,  2, 5, 'Great SQL book',     'Clear explanations, exactly what I needed.'),
(7,  4, 3, 'Nice dress',         'Good quality but colour slightly different from photos.'),
(8,  4, 4, 'Good sneakers',      'True to size, comfortable and stylish.'),
(9,  5, 5, 'Must-read book',     'Changed how I think about writing code.'),
(10, 5, 5, 'Best SQL resource',  'Every developer should have this.'),
(13, 7, 4, 'Good air fryer',     'Solid build, but delivery took 5 days.'),
(15, 5, 5, 'Amazing iPhone',     'Battery life is exceptional. Came sealed.');

-- DISPUTES
INSERT INTO disputes (item_id, raised_by, reason, description, status, resolution_notes, resolved_at) VALUES
(6, 3, 'Wrong Item',
 'I ordered SQL Performance Explained but received a different book.',
 'Resolved Buyer',
 'Seller confirmed wrong item shipped. Full refund issued to customer.',
 NOW() - INTERVAL '2 days');

-- COUPONS
INSERT INTO coupons (code, discount_type, discount_value, min_order_value, max_uses, valid_from, valid_to) VALUES
('WELCOME10', 'Percentage',   10,  5000, NULL, '2026-01-01', '2026-12-31'),
('LAGOS500',  'Fixed Amount', 500, 20000, 500, '2026-01-01', '2026-06-30'),
('FLASH20',   'Percentage',   20, 50000,  50, '2026-03-01', '2026-03-31');

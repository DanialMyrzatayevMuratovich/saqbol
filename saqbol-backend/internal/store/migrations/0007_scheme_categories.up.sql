-- Categories the ML rules return since SAQ-108. Without them a detection is
-- stored with an empty category.
INSERT INTO scam_categories (name, description) VALUES
    ('fake_relative', 'Родственник якобы попал в беду и просит срочно перевести деньги'),
    ('fake_investment', 'Инвестиции и заработок с гарантированной или невозможной доходностью'),
    ('malware', 'Файл .apk или ссылка на приложение, которое крадёт коды из SMS')
ON CONFLICT (name) DO NOTHING;

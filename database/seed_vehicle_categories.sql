-- ============================================================
-- Jeu de données de référence — catégories de véhicules (norme ACRISS)
-- Liste illustrative pour le développement / la démo.
-- Le référentiel officiel complet doit être chargé en production
-- depuis https://www.acriss.org/car-codes/
-- ============================================================

INSERT INTO vehicle_categories (acriss_code, label, daily_rate) VALUES
    ('MBMR', 'Mini, 2/4 portes, boîte manuelle, climatisation',              25.00),
    ('ECMR', 'Économique, 2/4 portes, boîte manuelle, climatisation',        30.00),
    ('CCMR', 'Compacte, 2/4 portes, boîte manuelle, climatisation',          35.00),
    ('IDMR', 'Intermédiaire, 4/5 portes, boîte manuelle, climatisation',     42.00),
    ('SDMR', 'Standard, 4/5 portes, boîte manuelle, climatisation',          50.00),
    ('FDAR', 'Grande routière, 4/5 portes, boîte automatique, climatisation', 65.00),
    ('PDAR', 'Premium, 4/5 portes, boîte automatique, climatisation',         80.00),
    ('LDAR', 'Luxe, 4/5 portes, boîte automatique, climatisation',           110.00);

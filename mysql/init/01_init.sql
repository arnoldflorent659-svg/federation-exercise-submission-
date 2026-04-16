CREATE DATABASE IF NOT EXISTS ops;
USE ops;

CREATE TABLE IF NOT EXISTS carriers (
    carrier_code  VARCHAR(20) PRIMARY KEY,
    carrier_name  VARCHAR(100) NOT NULL,
    region        VARCHAR(50) NOT NULL,
    sla_tier      VARCHAR(30) NOT NULL,
    support_email VARCHAR(120) NOT NULL
);

INSERT INTO carriers (carrier_code, carrier_name, region, sla_tier, support_email)
VALUES
    ('DHL',  'DHL Express',                  'Global',      'Gold',     'support@dhl.example'),
    ('FDX',  'FedEx',                        'NorthAmerica','Platinum', 'support@fedex.example'),
    ('UPS',  'UPS',                          'NorthAmerica','Gold',     'support@ups.example'),
    ('MAER', 'Maersk',                       'GlobalOcean', 'Silver',   'support@maersk.example'),
    ('CMA',  'CMA CGM',                      'GlobalOcean', 'Silver',   'support@cmacgm.example')
AS new
ON DUPLICATE KEY UPDATE
    carrier_name = new.carrier_name,
    region = new.region,
    sla_tier = new.sla_tier,
    support_email = new.support_email;

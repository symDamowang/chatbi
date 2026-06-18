SET NAMES utf8mb4;

USE chatbi_demo;

INSERT INTO dim_city (city_id, city_name, province_name) VALUES
  (1, '南京', '江苏'),
  (2, '苏州', '江苏'),
  (3, '无锡', '江苏'),
  (4, '常州', '江苏'),
  (5, '徐州', '江苏'),
  (6, '南通', '江苏');

INSERT INTO dim_product (product_id, product_name, product_type) VALUES
  (101, '宽带', '家庭业务'),
  (102, '移动', '个人业务'),
  (103, '政企专线', '政企业务');

INSERT INTO dim_community (community_id, community_name, city_id, city_name) VALUES
  (1001, '鼓楼花园', 1, '南京'),
  (1002, '雨花新城', 1, '南京'),
  (1003, '江宁东山', 1, '南京'),
  (2001, '姑苏老城', 2, '苏州'),
  (2002, '工业园区', 2, '苏州'),
  (3001, '梁溪中心', 3, '无锡'),
  (3002, '太湖新城', 3, '无锡'),
  (4001, '武进新城', 4, '常州'),
  (5001, '云龙湖畔', 5, '徐州'),
  (6001, '崇川中心', 6, '南通');

INSERT INTO dws_user_monthly (
  stat_month, city_id, city_name, product_id, product_name,
  active_user_cnt, churn_user_cnt, new_user_cnt, revenue_amount
) VALUES
  ('2026-05-01', 1, '南京', 101, '宽带', 128000, 2180, 3560, 21840000.00),
  ('2026-06-01', 1, '南京', 101, '宽带', 126500, 3260, 2880, 21050000.00),
  ('2026-05-01', 2, '苏州', 101, '宽带', 148000, 2020, 4120, 25260000.00),
  ('2026-06-01', 2, '苏州', 101, '宽带', 149200, 1980, 4300, 25620000.00),
  ('2026-05-01', 3, '无锡', 101, '宽带', 86000, 1180, 2360, 14220000.00),
  ('2026-06-01', 3, '无锡', 101, '宽带', 86800, 1240, 2450, 14410000.00),
  ('2026-05-01', 4, '常州', 101, '宽带', 72000, 960, 1850, 11680000.00),
  ('2026-06-01', 4, '常州', 101, '宽带', 72600, 1020, 1920, 11830000.00),
  ('2026-05-01', 5, '徐州', 101, '宽带', 93000, 1360, 2520, 13950000.00),
  ('2026-06-01', 5, '徐州', 101, '宽带', 92100, 1510, 2280, 13720000.00),
  ('2026-05-01', 6, '南通', 101, '宽带', 82000, 1040, 2180, 12940000.00),
  ('2026-06-01', 6, '南通', 101, '宽带', 82800, 990, 2300, 13120000.00);

INSERT INTO dws_complaint_daily (
  stat_date, city_id, city_name, community_id, community_name,
  product_id, product_name, complaint_type, complaint_cnt, valid_complaint_cnt
)
WITH RECURSIVE dates AS (
  SELECT DATE('2026-05-01') AS stat_date
  UNION ALL
  SELECT DATE_ADD(stat_date, INTERVAL 1 DAY)
  FROM dates
  WHERE stat_date < DATE('2026-06-12')
)
SELECT
  d.stat_date,
  c.city_id,
  c.city_name,
  cm.community_id,
  cm.community_name,
  101 AS product_id,
  '宽带' AS product_name,
  t.complaint_type,
  CASE
    WHEN c.city_name = '南京' AND d.stat_date BETWEEN '2026-06-01' AND '2026-06-07' THEN 18 + (cm.community_id % 7) + t.type_weight
    WHEN c.city_name = '南京' AND d.stat_date >= '2026-06-08' THEN 24 + (cm.community_id % 9) + t.type_weight
    WHEN c.city_name = '苏州' THEN 14 + (cm.community_id % 5) + t.type_weight
    WHEN c.city_name = '徐州' THEN 12 + (cm.community_id % 4) + t.type_weight
    ELSE 8 + (cm.community_id % 4) + t.type_weight
  END AS complaint_cnt,
  CASE
    WHEN c.city_name = '南京' AND d.stat_date BETWEEN '2026-06-01' AND '2026-06-07' THEN 15 + (cm.community_id % 6) + t.type_weight
    WHEN c.city_name = '南京' AND d.stat_date >= '2026-06-08' THEN 21 + (cm.community_id % 8) + t.type_weight
    WHEN c.city_name = '苏州' THEN 12 + (cm.community_id % 4) + t.type_weight
    WHEN c.city_name = '徐州' THEN 10 + (cm.community_id % 3) + t.type_weight
    ELSE 7 + (cm.community_id % 3) + t.type_weight
  END AS valid_complaint_cnt
FROM dates d
JOIN dim_community cm ON 1 = 1
JOIN dim_city c ON c.city_id = cm.city_id
JOIN (
  SELECT '掉线' AS complaint_type, 5 AS type_weight
  UNION ALL SELECT '网速慢', 3
  UNION ALL SELECT '费用争议', 1
) t ON 1 = 1;

INSERT INTO dws_network_quality_daily (
  stat_date, city_id, city_name, community_id, community_name,
  product_id, product_name, offline_alarm_cnt, poor_quality_user_cnt,
  total_user_cnt, avg_latency_ms
)
WITH RECURSIVE dates AS (
  SELECT DATE('2026-05-01') AS stat_date
  UNION ALL
  SELECT DATE_ADD(stat_date, INTERVAL 1 DAY)
  FROM dates
  WHERE stat_date < DATE('2026-06-12')
)
SELECT
  d.stat_date,
  c.city_id,
  c.city_name,
  cm.community_id,
  cm.community_name,
  101 AS product_id,
  '宽带' AS product_name,
  CASE
    WHEN c.city_name = '南京' AND cm.community_name = '雨花新城' AND d.stat_date >= '2026-06-08' THEN 18
    WHEN c.city_name = '南京' AND d.stat_date >= '2026-06-01' THEN 11
    WHEN c.city_name = '苏州' THEN 8
    ELSE 5
  END AS offline_alarm_cnt,
  CASE
    WHEN c.city_name = '南京' AND cm.community_name = '雨花新城' AND d.stat_date >= '2026-06-08' THEN 420
    WHEN c.city_name = '南京' AND d.stat_date >= '2026-06-01' THEN 260
    WHEN c.city_name = '苏州' THEN 210
    WHEN c.city_name = '徐州' THEN 190
    ELSE 130
  END AS poor_quality_user_cnt,
  CASE
    WHEN c.city_name = '南京' THEN 5200
    WHEN c.city_name = '苏州' THEN 6100
    WHEN c.city_name = '无锡' THEN 4300
    ELSE 3600
  END AS total_user_cnt,
  CASE
    WHEN c.city_name = '南京' AND cm.community_name = '雨花新城' AND d.stat_date >= '2026-06-08' THEN 78.50
    WHEN c.city_name = '南京' AND d.stat_date >= '2026-06-01' THEN 55.20
    WHEN c.city_name = '苏州' THEN 42.30
    ELSE 36.80
  END AS avg_latency_ms
FROM dates d
JOIN dim_community cm ON 1 = 1
JOIN dim_city c ON c.city_id = cm.city_id;

INSERT INTO ads_city_operation_daily (
  stat_date, city_id, city_name, broadband_active_user_cnt,
  broadband_churn_user_cnt, complaint_cnt, poor_quality_user_cnt,
  total_user_cnt, broadband_revenue_amount
)
WITH RECURSIVE dates AS (
  SELECT DATE('2026-05-01') AS stat_date
  UNION ALL
  SELECT DATE_ADD(stat_date, INTERVAL 1 DAY)
  FROM dates
  WHERE stat_date < DATE('2026-06-12')
)
SELECT
  d.stat_date,
  c.city_id,
  c.city_name,
  CASE c.city_name
    WHEN '南京' THEN 126500
    WHEN '苏州' THEN 149200
    WHEN '无锡' THEN 86800
    WHEN '常州' THEN 72600
    WHEN '徐州' THEN 92100
    ELSE 82800
  END AS broadband_active_user_cnt,
  CASE
    WHEN c.city_name = '南京' AND d.stat_date >= '2026-06-08' THEN 138
    WHEN c.city_name = '南京' AND d.stat_date >= '2026-06-01' THEN 112
    WHEN c.city_name = '徐州' THEN 58
    ELSE 42
  END AS broadband_churn_user_cnt,
  SUM(dc.valid_complaint_cnt) AS complaint_cnt,
  SUM(nq.poor_quality_user_cnt) AS poor_quality_user_cnt,
  SUM(nq.total_user_cnt) AS total_user_cnt,
  CASE c.city_name
    WHEN '南京' THEN 690000.00
    WHEN '苏州' THEN 840000.00
    WHEN '无锡' THEN 470000.00
    WHEN '常州' THEN 390000.00
    WHEN '徐州' THEN 450000.00
    ELSE 430000.00
  END AS broadband_revenue_amount
FROM dates d
JOIN dim_city c ON 1 = 1
JOIN dws_complaint_daily dc
  ON dc.stat_date = d.stat_date AND dc.city_id = c.city_id
JOIN dws_network_quality_daily nq
  ON nq.stat_date = d.stat_date AND nq.city_id = c.city_id
GROUP BY d.stat_date, c.city_id, c.city_name;

Select * from professors;

SELECT table_name,
       (xpath('/row/cnt/text()', xml_count))[1]::text::int AS exact_rows
FROM (
  SELECT table_name,
         query_to_xml(format('SELECT COUNT(*) AS cnt FROM %I', table_name), false, true, '') AS xml_count
  FROM information_schema.tables
  WHERE table_schema = 'public'
) t
ORDER BY exact_rows DESC;


select * from employments;

DELETE FROM Students 
WHERE first_name = 'Андрей' AND last_name = 'Алехин';

select * from students 
WHERE first_name = 'Андрей' AND last_name = 'Алехин';

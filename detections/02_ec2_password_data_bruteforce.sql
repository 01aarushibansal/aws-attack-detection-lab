-- T1552: many GetPasswordData calls from one identity in an hour
SELECT userArn, date_trunc('hour', eventTime) AS hour,
       count(*) AS calls, count(errorCode) AS failed_calls
FROM ct
WHERE eventName = 'GetPasswordData'
GROUP BY ALL
HAVING count(*) >= 5;

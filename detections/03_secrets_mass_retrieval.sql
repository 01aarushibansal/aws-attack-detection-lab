-- T1555.006: one identity reads many different secrets in an hour
SELECT userArn, date_trunc('hour', eventTime) AS hour,
       count(DISTINCT json_extract_string(requestParameters, '$.secretId')) AS secrets_read
FROM ct
WHERE eventName = 'GetSecretValue'
GROUP BY ALL
HAVING secrets_read >= 3;

-- T1562.008: attacker stops or changes logging to hide their tracks
SELECT eventTime, eventName, userArn, sourceIP,
       json_extract_string(requestParameters, '$.name') AS trail
FROM ct
WHERE eventSource = 'cloudtrail.amazonaws.com'
  AND eventName IN ('StopLogging', 'DeleteTrail', 'UpdateTrail', 'PutEventSelectors')
ORDER BY eventTime;

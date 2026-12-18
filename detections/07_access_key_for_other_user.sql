-- T1098.001: someone creates an access key for a different user
SELECT eventTime, userArn AS actor,
       json_extract_string(requestParameters, '$.userName') AS target_user
FROM ct
WHERE eventName = 'CreateAccessKey'
  AND json_extract_string(requestParameters, '$.userName') IS NOT NULL
  AND json_extract_string(requestParameters, '$.userName') != coalesce(callerUserName, '');

-- T1546: Lambda resource policy lets an outside account invoke the function
SELECT eventTime, userArn,
       json_extract_string(requestParameters, '$.functionName') AS function_name,
       json_extract_string(requestParameters, '$.principal') AS principal
FROM ct
WHERE eventSource = 'lambda.amazonaws.com'
  AND eventName LIKE 'AddPermission%'
  AND json_extract_string(requestParameters, '$.principal') NOT LIKE '%.amazonaws.com'
  AND json_extract_string(requestParameters, '$.principal') NOT LIKE '%' || recipientAccountId || '%';

-- T1537: disk snapshot shared with another account
SELECT eventTime, userArn,
       json_extract_string(requestParameters, '$.snapshotId') AS snapshot,
       requestParameters
FROM ct
WHERE eventName = 'ModifySnapshotAttribute'
  AND requestParameters LIKE '%createVolumePermission%'
  AND requestParameters LIKE '%"add"%';

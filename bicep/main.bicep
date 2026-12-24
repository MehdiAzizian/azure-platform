param location string = resourceGroup().location
param myIp string

resource storage 'Microsoft.Storage/storageAccounts@2023-05-01' = {
  name: 'sttfstate2440'
  location: location
  sku: {
    name: 'Standard_LRS'
  }
  kind: 'StorageV2'
    properties: {
    allowBlobPublicAccess: false
    minimumTlsVersion: 'TLS1_2'
    supportsHttpsTrafficOnly: true
    networkAcls: {
      defaultAction: 'Deny'
      bypass: 'AzureServices'
      ipRules: [
        {
          value: myIp
          action: 'Allow'
        }
      ]
    }
  }
}

resource blobService 'Microsoft.Storage/storageAccounts/blobServices@2023-05-01' = {
  parent: storage
  name: 'default'
  properties: {
    isVersioningEnabled: true
    deleteRetentionPolicy: {
      enabled: true
      days: 7
    }
    containerDeleteRetentionPolicy: {
      enabled: true
      days: 7
    }
  }
}

resource container 'Microsoft.Storage/storageAccounts/blobServices/containers@2023-05-01' = {
  parent: blobService
  name: 'tfstate'
}

resource lock 'Microsoft.Authorization/locks@2020-05-01' = {
  scope: storage
  name: 'lock-tfstate'
  properties: {
    level: 'CanNotDelete'
  }
}

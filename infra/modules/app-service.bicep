@description('Region. The same as the resource group, given by main.bicep.')
param location string

@description('Name of the web app. Part of its address, so it must be unique in all of Azure.')
param appName string

@description('Id of the App Service plan where the app runs.')
param appServicePlanId string

@description('Language and version, for example NODE|24-lts.')
param linuxFxVersion string

@description('Id of the Log Analytics workspace that gets the logs.')
param workspaceId string

resource appService 'Microsoft.Web/sites@2025-03-01' = {
  name: appName
  location: location
  properties: {
    serverFarmId: appServicePlanId
    httpsOnly: true
    siteConfig: {
      linuxFxVersion: linuxFxVersion
      // Kept commented out to match the course template for zip deployment.
      // alwaysOn: false
      // ftpsState: 'Disabled'
      appSettings: [
        // Required so App Service runs npm install during zip deployment.
        {
          name: 'SCM_DO_BUILD_DURING_DEPLOYMENT'
          value: 'true'
        }
        // Linux App Service sets PORT=8080 automatically; kept commented out for reference.
        // {
        //   name: 'PORT'
        //   value: '8080'
        // }
      ]
    }
  }
}

// Sends the app's logs to the workspace. Without it, nothing ends up there.
resource appServiceDiagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = {
  name: 'to-workspace'
  scope: appService
  properties: {
    workspaceId: workspaceId
    logs: [
      {
        category: 'AppServiceHTTPLogs'
        enabled: true
      }
      {
        category: 'AppServiceConsoleLogs'
        enabled: true
      }
    ]
  }
}

output appServiceUrl string = 'https://${appService.properties.defaultHostName}'

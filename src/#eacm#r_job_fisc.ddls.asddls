@AccessControl.authorizationCheck: #MANDATORY
@Metadata.allowExtensions: true
@ObjectModel.sapObjectNodeType.name: '/EACM/JOB_FISC'
@EndUserText.label: '###GENERATED Core Data Service Entity'
define root view entity /EACM/R_JOB_FISC
  as select from /EACM/JOB_FISC
{
  key bukrs as Bukrs,
  key vkorg as Vkorg,
  key gjahr as Gjahr,
  key zcdaz as Zcdaz,
  key period_no as PeriodNo,
  status as Status,
  bldat as Bldat,
  budat as Budat,
  blart as Blart,
  lifnr as Lifnr,
  periodicity as Periodicity,
  is_final as IsFinal,
  test_run as TestRun,
  @Semantics.amount.currencyCode: 'Waers'
  amount as Amount,
  @Consumption.valueHelpDefinition: [ {
    entity.name: 'I_CurrencyStdVH', 
    entity.element: 'Currency', 
    useForValidation: true
  } ]
  waers as Waers,
  xblnr as Xblnr,
  xblnr_gjahr as XblnrGjahr,
  belnr as Belnr,
  belnr_gjahr as BelnrGjahr,
  @Semantics.user.createdBy: true
  created_by as CreatedBy,
  @Semantics.systemDateTime.createdAt: true
  created_at as CreatedAt,
  @Semantics.user.lastChangedBy: true
  changed_by as ChangedBy,
  @Semantics.systemDateTime.lastChangedAt: true
  changed_at as ChangedAt,
  last_message as LastMessage
}

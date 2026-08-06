@AccessControl.authorizationCheck: #MANDATORY
@Metadata.allowExtensions: true
@ObjectModel.sapObjectNodeType.name: '/EACM/JOB_FIRR'
@EndUserText.label: '###GENERATED Core Data Service Entity'
define root view entity /EACM/R_JOB_FIRR
  as select from /EACM/JOB_FIRR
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
  ztpag as Ztpag,
  pa_fratt as PaFratt,
  p_zuonr as PZuonr,
  kokrs as Kokrs,
  status_field as StatusField,
  is_final as IsFinal,
  is_skipped as IsSkipped,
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

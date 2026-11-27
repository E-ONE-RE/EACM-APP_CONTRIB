@AccessControl.authorizationCheck: #MANDATORY
@Metadata.allowExtensions: true
@ObjectModel.sapObjectNodeType.name: '/eacm/pstato'
@EndUserText.label: '###GENERATED Core Data Service Entity'
define root view entity /EACM/R_ZPSTATO
  as select from /EACM/ZPSTATO
{
  key bukrs as Bukrs,
  key gjahr as Gjahr,
  key lifnr as Lifnr,
  key monat as Monat,
  status as Status,
  bldat as Bldat,
  budat as Budat,
  blart as Blart,
  ztpag as Ztpag,
  pa_fratt as PaFratt,
  p_zuonr as PZuonr,
  kokrs as Kokrs,
  pa_test as PaTest,
  post_zcdaz as PostZcdaz,
  period_type as PeriodType,
  period_no as PeriodNo,
  zecon_field as ZeconField,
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

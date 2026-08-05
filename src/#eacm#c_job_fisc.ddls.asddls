@Metadata.allowExtensions: true
@Metadata.ignorePropagatedAnnotations: true
@Endusertext: {
  Label: '###GENERATED Core Data Service Entity'
}
@Objectmodel: {
  Sapobjectnodetype.Name: '/EACM/JOB_FISC'
}
@AccessControl.authorizationCheck: #MANDATORY
define root view entity /EACM/C_JOB_FISC
  provider contract TRANSACTIONAL_QUERY
  as projection on /EACM/R_JOB_FISC
  association [1..1] to /EACM/R_JOB_FISC as _BaseEntity on $projection.BUKRS = _BaseEntity.BUKRS and $projection.VKORG = _BaseEntity.VKORG and $projection.GJAHR = _BaseEntity.GJAHR and $projection.ZCDAZ = _BaseEntity.ZCDAZ and $projection.PERIODNO = _BaseEntity.PERIODNO
{
  key Bukrs,
  key Vkorg,
  key Gjahr,
  key Zcdaz,
  key PeriodNo,
  Status,
  Bldat,
  Budat,
  Blart,
  Lifnr,
  Periodicity,
  IsFinal,
  TestRun,
  @Semantics: {
    Amount.Currencycode: 'Waers'
  }
  Amount,
  @Consumption: {
    Valuehelpdefinition: [ {
      Entity.Element: 'Currency', 
      Entity.Name: 'I_CurrencyStdVH', 
      Useforvalidation: true
    } ]
  }
  Waers,
  Xblnr,
  XblnrGjahr,
  Belnr,
  BelnrGjahr,
  @Semantics: {
    User.Createdby: true
  }
  CreatedBy,
  @Semantics: {
    Systemdatetime.Createdat: true
  }
  CreatedAt,
  @Semantics: {
    User.Lastchangedby: true
  }
  ChangedBy,
  @Semantics: {
    Systemdatetime.Lastchangedat: true
  }
  ChangedAt,
  LastMessage,
  _BaseEntity
}

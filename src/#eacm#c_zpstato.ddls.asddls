@Metadata.allowExtensions: true
@Metadata.ignorePropagatedAnnotations: true
@Endusertext: {
  Label: '###GENERATED Core Data Service Entity'
}
@Objectmodel: {
  Sapobjectnodetype.Name: '/eacm/pstato'
}
@AccessControl.authorizationCheck: #MANDATORY
define root view entity /EACM/C_ZPSTATO
  provider contract TRANSACTIONAL_QUERY
  as projection on /EACM/R_ZPSTATO
  association [1..1] to /EACM/R_ZPSTATO as _BaseEntity on $projection.BUKRS = _BaseEntity.BUKRS and $projection.GJAHR = _BaseEntity.GJAHR and $projection.LIFNR = _BaseEntity.LIFNR and $projection.MONAT = _BaseEntity.MONAT
{
  key Bukrs,
  key Gjahr,
  key Lifnr,
  key Monat,
  Status,
  Bldat,
  Budat,
  Blart,
  Ztpag,
  PaFratt,
  PZuonr,
  Kokrs,
  PaTest,
  PostZcdaz,
  PeriodType,
  PeriodNo,
  ZeconField,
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

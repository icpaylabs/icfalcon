import Nat "mo:core/Nat";

module {
  public type ApiError = { code : Nat32; message : Text };

  public type ApiResult<T> = { #ok : T; #err : ApiError };

  public func ok<T>(value : T) : ApiResult<T> {
    #ok(value);
  };

  public func err<T>(code : Nat32, message : Text) : ApiResult<T> {
    #err({ code; message });
  };

  public func entityErr<T>(entity : Text, field : Text, message : Text) : ApiResult<T> {
    #err({ code = badRequest; message = entity # "." # field # ": " # message });
  };

  public func rateLimited<T>(retryAfterSec : Nat) : ApiResult<T> {
    #err({
      code = tooManyRequests;
      message = "Too many requests. Retry after " # Nat.toText(retryAfterSec) # "s";
    });
  };

  public let badRequest : Nat32 = 400;
  public let unauthorized : Nat32 = 401;
  public let forbidden : Nat32 = 403;
  public let notFound : Nat32 = 404;
  public let conflict : Nat32 = 409;
  public let payloadTooLarge : Nat32 = 413;
  public let unprocessableEntity : Nat32 = 422;
  public let tooManyRequests : Nat32 = 429;
  public let serviceUnavailable : Nat32 = 503;
  public let gatewayTimeout : Nat32 = 504;
};

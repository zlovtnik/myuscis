(* Unified Monad toolkit for the project. *)
module Result_ext = struct
  type ('a, 'e) t = ('a, 'e) result

  let return x = Ok x
  let error e = Error e

  let map f = function Ok x -> Ok (f x) | Error e -> Error e
  let bind m f = match m with Ok x -> f x | Error e -> Error e

  let ( >>= ) = bind
  let ( >>| ) m f = map f m
  let ( let* ) = bind
  let ( let+ ) m f = map f m

  let apply mf mx = match mf, mx with Ok f, Ok x -> Ok (f x) | Error e, _ | _, Error e -> Error e
  let ( <*> ) = apply

  let traverse f xs =
    let rec aux acc = function
      | [] -> Ok (List.rev acc)
      | y :: ys -> (match f y with Ok v -> aux (v :: acc) ys | Error e -> Error e)
    in
    aux [] xs

  let sequence xs = traverse (fun x -> x) xs
end

module Option_ext = struct
  type 'a t = 'a option

  let return x = Some x
  let none = None

  let map f = function Some x -> Some (f x) | None -> None
  let bind m f = match m with Some x -> f x | None -> None

  let ( >>= ) = bind
  let ( >>| ) m f = map f m
  let ( let* ) = bind

  let to_result ~error = function Some x -> Ok x | None -> Error error
  let of_result = function Ok x -> Some x | Error _ -> None
end

module IO = struct
  type 'a t = 'a Lwt.t

  let return = Lwt.return
  let bind = Lwt.bind
  let map = Lwt.map

  let ( >>= ) = bind
  let ( >>| ) m f = map f m
  let ( let* ) = bind

  let of_result = function Ok x -> return x | Error e -> Lwt.fail_with (Printexc.to_string e)

  let to_result (m : 'a Lwt.t) : ('a, string) result Lwt.t =
    Lwt.catch (fun () -> Lwt.map (fun x -> Ok x) m) (fun exn -> Lwt.return (Error (Printexc.to_string exn)))

  let delay = Lwt_unix.sleep
end
(*
  Monad toolkit (Result, Option, IO) with utility combinators.
  Small, idiomatic helpers for FP-style code in this repo.
*)

module Result = struct
  type ('a, 'e) t = ('a, 'e) result

  let return x : ('a, 'e) t = Ok x
  let error e : ('a, 'e) t = Error e

  let map (f : 'a -> 'b) (m : ('a, 'e) t) : ('b, 'e) t =
    match m with Ok x -> Ok (f x) | Error e -> Error e

  let bind (m : ('a, 'e) t) (f : 'a -> ('b, 'e) t) : ('b, 'e) t =
    match m with Ok x -> f x | Error e -> Error e

  let ( >>= ) = bind
  let ( >>| ) m f = map f m
  let ( let* ) = bind
  let ( let+ ) m f = map f m

  let apply mf mx = match mf, mx with Ok f, Ok x -> Ok (f x) | Error e, _ | _, Error e -> Error e
  let ( <*> ) = apply

  let sequence (xs : ('a, 'e) t list) : ('a list, 'e) t =
    let rec aux acc = function
      | [] -> Ok (List.rev acc)
      | x :: xs' -> (match x with Ok v -> aux (v :: acc) xs' | Error e -> Error e)
    in
    aux [] xs

  let traverse (f : 'a -> ('b, 'e) t) (xs : 'a list) : ('b list, 'e) t =
    let rec aux acc = function
      | [] -> Ok (List.rev acc)
      | x :: xs' -> (match f x with Ok y -> aux (y :: acc) xs' | Error e -> Error e)
    in
    aux [] xs

  let of_option ~error = function Some x -> Ok x | None -> Error error
  let to_option = function Ok x -> Some x | Error _ -> None
end

module Option = struct
  type 'a t = 'a option

  let return x = Some x
  let none = None

  let map f = function Some x -> Some (f x) | None -> None
  let bind m f = match m with Some x -> f x | None -> None

  let ( >>= ) = bind
  let ( >>| ) m f = map f m
  let ( let* ) = bind

  let to_result ~error = function Some x -> Ok x | None -> Error error
  let of_result = function Ok x -> Some x | Error _ -> None
end

module IO = struct
  type 'a t = 'a Lwt.t

  let return = Lwt.return
  let bind = Lwt.bind
  let map = Lwt.map

  let ( >>= ) = bind
  let ( >>| ) m f = map f m
  let ( let* ) = bind

  let of_result = function Ok x -> return x | Error e -> Lwt.fail_with ("Error: " ^ (Printexc.to_string e))

  let to_result (m : 'a Lwt.t) : ('a, string) result Lwt.t =
    Lwt.catch (fun () -> Lwt.map (fun x -> Ok x) m) (fun exn -> Lwt.return (Error (Printexc.to_string exn)))

  let delay seconds = Lwt_unix.sleep seconds
end
(** Functional error handling module inspired by Cats Either monad *)
module Result_ext = struct
  type ('a, 'e) t = ('a, 'e) result

  let return x = Ok x
  let error e = Error e

  let bind m f = match m with
    | Ok x -> f x
    | Error e -> Error e

  let map f m = match m with
    | Ok x -> Ok (f x)
    | Error e -> Error e

  let map_error f m = match m with
    | Ok x -> Ok x
    | Error e -> Error (f e)

  let ( >>= ) = bind
  let ( >>| ) m f = map f m
  let ( let* ) = bind
  let ( let+ ) m f = map f m

  (* Applicative operations *)
  let apply mf mx = match mf, mx with
    | Ok f, Ok x -> Ok (f x)
    | Error e, _ | _, Error e -> Error e

  let ( <*> ) = apply

  (* Traverse operations *)
  let traverse (f : 'a -> ('b, 'e) t) (xs : 'a list) : ('b list, 'e) t =
    let rec aux acc = function
      | [] -> Ok (List.rev acc)
      | x :: xs' ->
        match f x with
        | Ok y -> aux (y :: acc) xs'
        | Error e -> Error e
    in
    aux [] xs

  let sequence (xs : ('a, 'e) t list) : ('a list, 'e) t = traverse (fun x -> x) xs
end

(** Option monad extensions *)
module Option_ext = struct
  type 'a t = 'a option

  let return x = Some x
  let none = None

  let bind m f = match m with
    | Some x -> f x
    | None -> None

  let map f m = match m with
    | Some x -> Some (f x)
    | None -> None

  let ( >>= ) = bind
  let ( >>| ) m f = map f m
  let ( let* ) = bind
  let ( let+ ) m f = map f m

  let to_result ~error = function
    | Some x -> Ok x
    | None -> Error error

  let of_result = function
    | Ok x -> Some x
    | Error _ -> None
end

(** IO monad using Lwt *)
module IO = struct
  type 'a t = 'a Lwt.t

  let return = Lwt.return
  let bind = Lwt.bind
  let map = Lwt.map

  let ( >>= ) = bind
  let ( >>| ) m f = map f m
  let ( let* ) = bind
  let ( let+ ) m f = map f m

  (* Lift result into IO *)
  let of_result = function
    | Ok x -> return x
    | Error e -> Lwt.fail_with (Printf.sprintf "Error: %s" e)

  (* Catch exceptions and convert to Result *)
  let to_result m =
    Lwt.catch
      (fun () -> m >>| fun x -> Ok x)
      (fun exn -> return (Error (Printexc.to_string exn)))
end

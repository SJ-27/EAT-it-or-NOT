# 〈먹을까 말까〉 모음

먹을까, 말까. 계속 그것만 고민하는 게임.

**▶ 사이트 바로가기: [sj-27.github.io/EAT-it-or-NOT](https://sj-27.github.io/EAT-it-or-NOT/)**

졸업전시 트랜스미디어 프로젝트 〈먹을까 말까〉의 모음 사이트예요. 게임 하나에서 출발해 소설·만화·영화·보드게임·리듬게임·앨범·홍보로 펼쳐진 작품들을 한곳에 모았어요. 전시는 끝났고, 지금은 누구나 웹에서 둘러볼 수 있는 상설판이에요.

## 폴더

| 폴더 | 내용 |
|---|---|
| `/` | 모음 사이트 |
| `game/` | 게임 〈먹을까 말까〉 |
| `rhythm/` | 리듬게임 |
| `board/` | 보드게임 〈겨울 대비〉 웹판 (혼자 하기 · 온라인 방) |
| `album/` | 음악 감상실 |
| `test/` | 성격(칭호) 테스트, 결과 공유 페이지(`test/r/`) |
| `movie/` | 실사 영화 예고편 |
| `pages/` | 웹소설, 스토리 단편 만화, 4컷 만화, 게임 트레일러, 키비주얼 갤러리 |
| `Novel-mobile/` | 웹소설 휴대폰 전용 읽기 페이지 |
| `admin272727/` | 링크 클릭 수 (비밀번호 필요) |
| `lib/`, `fonts/`, `thumbs/` | 공용 스크립트, 도트 글꼴, 썸네일 |
| `tools/` | Supabase 설정 SQL |

## 지금 공개 상태

- 웹소설은 1~2화까지 공개, 3~5화는 '준비 중'이에요.
- 스토리 단편 만화는 5쪽까지 공개, 그 뒤는 '준비 중'이에요.
- 전시 때 쓰던 자동 재생은 꺼 두었어요. 코드는 남아 있어서 `index.html`의 `ATTRACT`를 `true`로 바꾸면 다시 켜져요.
- 게임 기록(닉네임·최고 점수·도감)은 브라우저에 남아요. 전시처럼 자동 재생 때 기록을 지우려면 `index.html`의 `KEEP_RECORDS`를 `false`로 바꿔요.

## GitHub Pages

저장소 Settings → Pages → Branch를 `main` / `(root)`로 두면 `https://sj-27.github.io/EAT-it-or-NOT/`에서 열려요. 파일을 올리고 1~2분 뒤 반영돼요.

예전 주소 `sj-27.github.io/EAT-or-NOT/`는 저장소 이름을 바꾸면서 더 이상 열리지 않아요.

## Supabase (랭킹·클릭 기록)

- 게임 랭킹, 테스트 결과 수, 링크 클릭 수, 보드게임 온라인 방이 Supabase를 써요.
- `config.js`에는 Publishable(anon) 키만 넣어요. secret 키는 절대 넣지 않아요.
- 처음 설정할 때 `tools/supabase-schema.sql`을 Supabase SQL Editor에서 한 번 실행해요.
- `admin272727/` 비밀번호는 저장소에 없고 Supabase의 `click_admin` 표에 암호화해서 저장돼 있어요. 바꾸려면 SQL Editor에서 아래를 실행해요.

```sql
insert into public.click_admin (id, pw_hash)
values (1, encode(sha256(convert_to('새 비밀번호', 'UTF8')), 'hex'))
on conflict (id) do update set pw_hash = excluded.pw_hash;
```

## 공유 썸네일

링크를 메신저에 보낼 때 뜨는 그림은 각 폴더의 `og.png`(1200×630)예요. 모음 사이트는 `og.png`, 게임 `game/og.png`, 리듬게임 `rhythm/og.png`, 보드게임 `board/og.png`, 앨범 `album/og.png`, 웹소설 `Novel-mobile/og.png`, 테스트 결과 `test/og/`.

제작 · 토성(@SATURN97v_) · Claude(Anthropic)의 도움을 받아 만들었어요.

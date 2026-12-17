-- 온라인 랭킹 표 만들기 (11장)
-- Supabase 대시보드 → SQL Editor → New query 에 이 파일 내용을 통째로 붙여넣고 Run 한다. 한 번만 실행한다.

-- 1. 표: 닉네임, 점수, 스테이지(1 초급 / 2 중급 / 3 상급), 등록 시각
create table public.scores (
  id bigint generated always as identity primary key,  -- 번호: 서버가 자동으로 매긴다
  created_at timestamptz not null default now(),      -- 등록 시각: 서버가 now()로 기록한다 (브라우저는 보내지 않는다)
  name text not null,                                  -- 닉네임 (실명·학번은 받지 않는다)
  score integer not null,                              -- 점수 (정수. 글자로 저장하면 정렬이 깨진다)
  stage smallint not null                              -- 스테이지
);

-- 2. RLS(행 수준 보안) 켜기: 켜는 순간 모든 동작이 막히고, 아래에서 허용한 것만 된다
alter table public.scores enable row level security;

-- 3. 공개용 키(anon)로 할 수 있는 일을 좁힌다: 읽기 전부 + 등록은 name, score, stage 세 칸만
--    (created_at과 id는 브라우저가 아예 넣을 수 없다 → 등록 시각을 조작할 수 없다)
revoke all on public.scores from anon, authenticated;
grant select on public.scores to anon;
grant insert (name, score, stage) on public.scores to anon;

-- 4. 정책: 읽기는 누구나
create policy "랭킹 읽기 허용" on public.scores
  for select to anon
  using (true);

-- 5. 정책: 등록은 누구나. 단 조건을 벗어나면 서버가 거절한다 (브라우저 코드를 고쳐도 지나갈 수 없다)
create policy "점수 등록 허용" on public.scores
  for insert to anon
  with check (
    score between 0 and 1000000
    and char_length(name) between 1 and 8
    and stage between 1 and 3
  );

-- 6. 수정(UPDATE)·삭제(DELETE) 정책은 만들지 않는다 = 아무도 못 한다
--    잘못된 기록은 대시보드의 Table Editor에서 관리자가 직접 지운다

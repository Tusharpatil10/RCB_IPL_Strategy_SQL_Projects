use ipl;

select * from Player;
select * from Extra_Runs;
select * from Batting_Style;
select * from Bowling_Style;
select * from Country;
select * from Season;
select * from City;
select * from Outcome;
select * from Win_By;
select * from Wicket_Taken;
select * from Venue;
select * from Extra_Type;
select * from Out_Type;
select * from Toss_Decision;
select * from Umpire;
select * from Team;
select * from Ball_by_Ball;
select * from Matches;
select * from Rolee;
select * from Player_Match;


-- 01. List the different dtypes of columns in table “ball_by_ball” (using information schema)

select
    column_name,
    data_type
from information_schema.columns
where table_schema = 'ipl'
   and table_name = 'ball_by_ball'
order by column_name;


-- 02. What is the total number of runs scored in 1st season by RCB (bonus: also include the extra runs using the extra runs table)

select * from Matches;
select * from ball_by_ball;
select * from Season;
select * from Extra_Runs;

select 
    m.match_id,
    date(m.match_date) as match_date,
    sum(b.runs_scored) as runs_from_bat,
    sum(ifnull(e.extra_runs,0)) as extra_runs,
    sum(b.runs_scored + ifnull(e.extra_runs,0)) as total_runs
from ball_by_ball b
join matches m on b.match_id = m.match_id
left join extra_runs e 
       on b.match_id = e.match_id
      and b.innings_no = e.innings_no
      and b.over_id = e.over_id
      and b.ball_id = e.ball_id
where m.season_id = 6     
  and b.team_batting = 2    
group by m.match_id, m.match_date
order by m.match_id;


select sum(b.runs_scored + ifnull(e.extra_runs,0)) as total_runs_rcb_season1
from ball_by_ball b
join matches m on b.match_id = m.match_id
left join extra_runs e 
       on b.match_id = e.match_id
      and b.innings_no = e.innings_no
      and b.over_id = e.over_id
      and b.ball_id = e.ball_id
where m.season_id = 6
  and b.team_batting = 2;


-- 03. How many players were more than the age of 25 during season 2014?

select * from Player;
select * from Matches;
select * from Player_Match;
select * from Season;

select count(distinct p.player_id) as players_age_above_25
from player p
join player_match pm on pm.player_id = p.player_id
join matches m on m.match_id = pm.match_id
join season s on s.season_id = m.season_id
where s.season_year = 2014
  and timestampdiff(year, p.dob, '2014-01-01') > 25;


-- 04.How many matches did RCB win in 2013? 

select * from Matches;
select * from Team;
select * from Season;

select count(*) as rcb_win_2013
from team t
join matches m on m.match_winner = t.team_id
join season s on s.season_id = m.season_id
where s.season_year = 2013
  and t.team_name = 'Royal Challengers Bangalore';


-- 05.List the top 10 players according to their strike rate in the last 4 seasons 

select * From Matches;
select * From Ball_by_Ball;
select * From Season;
select * From Matches;

select 
    p.player_name,
    round((sum(b.runs_scored) / count(b.ball_id)) * 100, 2) as strike_rate
from ball_by_ball b
join matches m on m.match_id = b.match_id
join player p on p.player_id = b.striker
where m.season_id in (
      select season_id
      from season
      order by season_year desc
      limit 4
)
group by p.player_name
order by strike_rate desc
limit 10;

-- OR

with last4season as (
     select season_id
     from season
     order by season_year desc
     limit 4
),
players as (
     select striker,
            sum(runs_scored) as total_runs,
            count(ball_id) as balls_faced
     from ball_by_ball b
     join matches m on b.match_id = m.match_id
     where m.season_id in (select season_id from last4season)
     group by striker
)
select p.player_name,
       round((total_runs / balls_faced) * 100, 2) as strike_rate
from players ps
join player p on p.player_id = ps.striker
order by strike_rate desc
limit 10;


-- 06. What are the average runs scored by each batsman considering all the seasons?
      
select * from Ball_by_Ball;
select * from Matches;
select * from Player;

select
    p.player_name as batsman,
    sum(b.runs_scored) as total_runs,
    count(distinct b.match_id) as innings_played,
    round(sum(b.runs_scored) / count(distinct b.match_id), 2) as avg_runs
from ball_by_ball b
join player p on p.player_id = b.striker
group by p.player_name
order by avg_runs desc;
  
-- OR

with player_runs as (
    select striker as player_id, sum(runs_scored) as total_runs
    from ball_by_ball
    group by striker
),
player_innings as (
    select striker as player_id,
           count(distinct concat(match_id,'-',innings_no)) as innings_played
    from ball_by_ball
    group by striker
)
select p.player_name,
       r.total_runs,
       i.innings_played,
       round(r.total_runs / i.innings_played, 2) as avg_runs
from player_runs r
join player_innings i on r.player_id = i.player_id
join player p on p.player_id = r.player_id
order by avg_runs desc;


-- 07. What are the average wickets taken by each bowler considering all the seasons?

select * from Ball_by_Ball;
select * from Wicket_Taken;
select * from Matches;
select * from Player;


with player_wickets as (
        select wt.Match_id, b.Bowler, wt.Player_out
        from Wicket_Taken wt
        left join Ball_by_Ball b
           on b.Match_Id = wt.Match_Id
		   and b.Innings_No = wt.Innings_No
           and b.Over_Id = wt.Over_Id
           and b.Ball_Id = wt.Ball_Id
)
select
   dense_rank() over(order by round(count(Player_Out) / count(distinct Match_Id), 2) desc) as 'rank',
   p.Player_Name,
   count(Player_Out) as wickets_taken,
   count(distinct Match_Id) as matches_played,
   round(count(Player_Out) / count(distinct Match_Id), 2) as avg_wickets_taken
from player_wickets b
join Player p on b.Bowler = p.Player_id
group by p.Player_Name;  


-- 08. List all the players who have average runs scored greater than the overall average and who have taken wickets greater than the overall average

with player_avg_runs as (
    select p.player_id,
           p.player_name,
           sum(bb.runs_scored) as total_runs,
           count(distinct bb.match_id) as matches_played,
           round(sum(bb.runs_scored)/count(distinct bb.match_id),2) as avg_runs
    from ball_by_ball bb
    join player p on bb.striker = p.player_id
    group by p.player_id, p.player_name
),
overall_avg_runs as (
    select avg(avg_runs) as overall_avg_runs
    from player_avg_runs
),
player_wickets as (
    select p.player_id,
           p.player_name,
           count(wt.player_out) as total_wickets,
           count(distinct bb.match_id) as matches_bowled,
           round(count(wt.player_out)/count(distinct bb.match_id),2) as avg_wickets
    from ball_by_ball bb
    join wicket_taken wt on bb.match_id = wt.match_id
                        and bb.innings_no = wt.innings_no
                        and bb.over_id = wt.over_id
                        and bb.ball_id = wt.ball_id
    join player p on bb.bowler = p.player_id
    group by p.player_id, p.player_name
),
overall_avg_wickets as (
    select avg(avg_wickets) as overall_avg_wickets
    from player_wickets
)
select pr.player_id,
       pr.player_name,
       pr.avg_runs,
       pw.avg_wickets
from player_avg_runs pr
join player_wickets pw on pr.player_id = pw.player_id
join overall_avg_runs oar
join overall_avg_wickets oaw
where pr.avg_runs > oar.overall_avg_runs
  and pw.avg_wickets > oaw.overall_avg_wickets
order by pr.avg_runs desc, pw.avg_wickets desc;


-- 09. Create a table rcb_record table that shows the wins and losses of RCB in an individual venue.

select * from Team;
select * from Matches;
select * from Venue;

drop table rcb_record;

create table rcb_record as
select 
    v.venue_name,
    sum(case when m.match_winner = 2 then 1 else 0 end) as wins,
    sum(case when m.match_winner != 2
             and (m.team_1 = 2 or m.team_2 = 2) 
             then 1 else 0 end) as losses
from matches m
join venue v on m.venue_id = v.venue_id
where m.team_1 = 2 or m.team_2 = 2
group by v.venue_name;

with rcb_records as (
    select
        v.venue_name,
        count(*) as total_matches,
        sum(case when match_winner = 2 then 1 else 0 end) as rcb_wins,
        sum(case when match_winner <> 2 then 1 else 0 end) as rcb_loses,
        sum(case when match_winner is null then 1 else 0 end) as no_result
    from matches m 
    join venue v on v.venue_id = m.venue_id
    where team_1 = 2 or team_2 = 2
    group by v.venue_name
)
select * from rcb_records;

-- or

create table rcb_record as
select 
    v.venue_name,
    sum(case when m.match_winner = t.team_id then 1 else 0 end) as wins,
    sum(case when m.match_winner <> t.team_id 
             and (m.team_1 = t.team_id or m.team_2 = t.team_id)
             then 1 else 0 end) as losses
from matches m
join venue v 
    on m.venue_id = v.venue_id
join team t 
    on t.team_id = m.team_1 or t.team_id = m.team_2
where t.team_name = 'Royal Challengers Bangalore'
group by v.venue_name;

select * from rcb_record;

-- 10. What is the impact of bowling style on wickets taken?

select 
    bs.bowling_skill,
    count(wt.kind_out) as wickets_taken
from bowling_style bs
join player p on bs.bowling_id = p.bowling_skill
join ball_by_ball bb on bb.bowler = p.player_id
join wicket_taken wt 
       on bb.match_id = wt.match_id
      and bb.innings_no = wt.innings_no
      and bb.over_id = wt.over_id
      and bb.ball_id = wt.ball_id
group by bs.bowling_skill
order by wickets_taken desc;

select 
    bs.bowling_skill,
    count(distinct concat(bb.match_id,'-',bb.innings_no,'-',bb.over_id,'-',bb.ball_id)) as total_balls_bowled,
    count(wt.kind_out) as wickets_taken,
    round(
        count(distinct concat(bb.match_id,'-',bb.innings_no,'-',bb.over_id,'-',bb.ball_id)) /
        nullif(count(wt.kind_out),0), 2
    ) as balls_per_wicket
from bowling_style bs
join player p 
    on bs.bowling_id = p.bowling_skill
join ball_by_ball bb 
    on bb.bowler = p.player_id
left join wicket_taken wt 
       on bb.match_id = wt.match_id
      and bb.innings_no = wt.innings_no
      and bb.over_id = wt.over_id
      and bb.ball_id = wt.ball_id
group by bs.bowling_skill
order by wickets_taken desc;


-- 11. Write the SQL query to provide a status of whether the performance of the team is better than the previous year's performance on the basis of the number of runs scored by the team in the season and the number of wickets taken 

select 
    s.season_year,
    t.team_name,
    sum(case when bb.team_batting = t.team_id then bb.runs_scored end) as this_year_runs,
    coalesce(
        lag(sum(case when bb.team_batting = t.team_id then bb.runs_scored end))
            over(partition by t.team_id order by s.season_year),0
    ) as prev_year_runs,
    count(wt.player_out) as this_year_wickets,
    coalesce(
        lag(count(wt.player_out))
            over(partition by t.team_id order by s.season_year),0
    ) as prev_year_wickets,
    case
        when sum(case when bb.team_batting = t.team_id then bb.runs_scored end) >
             coalesce(lag(sum(case when bb.team_batting = t.team_id then bb.runs_scored end))
                      over(partition by t.team_id order by s.season_year),0)
         and count(wt.player_out) >
             coalesce(lag(count(wt.player_out))
                      over(partition by t.team_id order by s.season_year),0)
        then 'overall improved'

        when sum(case when bb.team_batting = t.team_id then bb.runs_scored end) >
             coalesce(lag(sum(case when bb.team_batting = t.team_id then bb.runs_scored end))
                      over(partition by t.team_id order by s.season_year),0)
         and count(wt.player_out) <
             coalesce(lag(count(wt.player_out))
                      over(partition by t.team_id order by s.season_year),0)
        then 'batting improved'

        when sum(case when bb.team_batting = t.team_id then bb.runs_scored end) <
             coalesce(lag(sum(case when bb.team_batting = t.team_id then bb.runs_scored end))
                      over(partition by t.team_id order by s.season_year),0)
         and count(wt.player_out) >
             coalesce(lag(count(wt.player_out))
                      over(partition by t.team_id order by s.season_year),0)
        then 'bowling improved'

        when sum(case when bb.team_batting = t.team_id then bb.runs_scored end) =
             coalesce(lag(sum(case when bb.team_batting = t.team_id then bb.runs_scored end))
                      over(partition by t.team_id order by s.season_year),0)
         and count(wt.player_out) =
             coalesce(lag(count(wt.player_out))
                      over(partition by t.team_id order by s.season_year),0)
        then 'same'

        else 'decline'
    end as performance_status

from ball_by_ball bb
join wicket_taken wt 
       on bb.match_id = wt.match_id
      and bb.innings_no = wt.innings_no
      and bb.over_id = wt.over_id
      and bb.ball_id = wt.ball_id
join matches m on m.match_id = bb.match_id
join season s on s.season_id = m.season_id
join team t on t.team_id in (bb.team_batting, bb.team_bowling)
group by s.season_year, t.team_name, t.team_id
order by t.team_name, s.season_year;


-- 12. Can you derive more KPIs for the team strategy?

select 
    t.team_name,
    round(sum(case when bb.over_id between 1 and 6 then bb.runs_scored end) 
         / count(distinct case when bb.over_id between 1 and 6 then concat(bb.match_id, bb.innings_no) end), 2)
         as avg_powerplay_runs,
    round(sum(case when bb.over_id between 1 and 6 and wt.player_out is not null then 1 end)
         / count(distinct case when bb.over_id between 1 and 6 then concat(bb.match_id, bb.innings_no) end), 2)
         as avg_powerplay_wickets_lost,
    round(sum(case when bb.over_id between 17 and 20 then bb.runs_scored end) * 100.0 
         / nullif(count(case when bb.over_id between 17 and 20 then 1 end), 0), 2)
         as avg_death_overs_strike_rate,
    round(sum(case when bb.runs_scored in (4,6) then 1 end)
         / nullif(count(bb.ball_id), 0) * 100, 2)
         as boundary_percentage,
    round(nullif(count(bb.ball_id),0) / nullif(sum(case when bb.runs_scored in (4,6) then 1 end),0),2)
         as balls_per_boundary,
    round(sum(case when bb.striker_batting_position <= 3 then bb.runs_scored end) * 100.0
         / nullif(sum(bb.runs_scored), 0), 2)
         as top_order_contribution_percentage
from ball_by_ball bb
join team t on t.team_id = bb.team_batting
left join wicket_taken wt 
       on bb.match_id = wt.match_id
      and bb.over_id = wt.over_id
      and bb.ball_id = wt.ball_id
      and bb.innings_no = wt.innings_no
group by t.team_name
order by t.team_name;


with top_order_stats as (
    select bb.match_id, t.team_name,
           sum(runs_scored) as top_order_runs,
           sum(sum(runs_scored)) over(partition by bb.match_id) as total_runs
    from ball_by_ball bb
    join team t on t.team_id = bb.team_batting
    where bb.striker_batting_position <= 3
    group by bb.match_id, t.team_name
),
powerplay_stats as (
    select m.match_id, t.team_name,
           sum(bb.runs_scored) as powerplay_runs,
           count(wt.player_out) as wickets_lost
    from matches m
    join ball_by_ball bb on m.match_id = bb.match_id
    join team t on t.team_id = bb.team_batting
    left join wicket_taken wt on bb.match_id = wt.match_id
        and bb.over_id = wt.over_id and bb.ball_id = wt.ball_id
    where bb.over_id between 1 and 6
    group by m.match_id, t.team_name
),
death_overs_stats as (
    select m.match_id, t.team_name,
           sum(bb.runs_scored) as death_overs_runs,
           count(bb.ball_id) as balls_faced
    from matches m
    join ball_by_ball bb on m.match_id = bb.match_id
    join team t on t.team_id = bb.team_batting
    where bb.over_id between 17 and 20
    group by m.match_id, t.team_name
),
boundary_stats as (
    select m.match_id, t.team_name,
           sum(case when bb.runs_scored in (4,6) then 1 end) as boundaries,
           count(bb.ball_id) as total_balls
    from matches m
    join ball_by_ball bb on m.match_id = bb.match_id
    join team t on t.team_id = bb.team_batting
    group by m.match_id, t.team_name
)
select p.team_name,
       round(avg(p.powerplay_runs),2) as avg_powerplay_runs,
       round(avg(p.wickets_lost),2) as avg_powerplay_wickets_lost,
       round(avg(d.death_overs_runs / d.balls_faced *100),2) as avg_death_over_strike_rate,
       round(avg(b.boundaries),2) as avg_boundaries_per_match,
       round(avg(nullif(b.total_balls,0)/nullif(b.boundaries,0)),2) as balls_per_boundary,
       round(avg(s.top_order_runs/s.total_runs*100),2) as top_order_contribution_percent
from powerplay_stats p
join death_overs_stats d on p.match_id = d.match_id
join boundary_stats b on p.match_id = b.match_id
join top_order_stats s on p.match_id = s.match_id
group by p.team_name
order by p.team_name;


-- 13. Using SQL, write a query to find out the average wickets taken by each bowler in each venue. Also, rank the gender according to the average value.

with bowler_avg as(
select p.player_id,p.player_name,v.venue_name,
round(count(wt.player_out)/count(distinct m.match_id),2) avg_wickets
from ball_by_ball bb
join wicket_taken wt on bb.match_id=wt.match_id and bb.innings_no=wt.innings_no
and bb.over_id=wt.over_id and bb.ball_id=wt.ball_id
join player p on bb.bowler=p.player_id
join matches m on bb.match_id=m.match_id
join venue v on m.venue_id=v.venue_id
group by p.player_id,p.player_name,v.venue_name)
select player_id,player_name,venue_name,avg_wickets,
row_number() over(order by avg_wickets desc) wicket_rank
from bowler_avg
order by wicket_rank;


-- 14. Which of the given players have consistently performed well in past seasons? (will you use any visualization to solve the problem)

with batting as(
select p.player_id,p.player_name,s.season_year,sum(b.runs_scored) total_runs
from ball_by_ball b
join matches m on b.match_id=m.match_id
join season s on m.season_id=s.season_id
join player p on b.striker=p.player_id
group by p.player_id,p.player_name,s.season_year
),
bowling as(
select p.player_id,p.player_name,s.season_year,count(w.player_out) total_wickets
from ball_by_ball b
join wicket_taken w on b.match_id=w.match_id and b.over_id=w.over_id
and b.ball_id=w.ball_id and b.innings_no=w.innings_no
join matches m on b.match_id=m.match_id
join season s on m.season_id=s.season_id
join player p on b.bowler=p.player_id
group by p.player_id,p.player_name,s.season_year
)
select b.player_id,b.player_name,
count(distinct b.season_year) best_seasons
from(
    select player_id,player_name,season_year from batting where total_runs>400
    union all
    select player_id,player_name,season_year from bowling where total_wickets>15
) b
group by b.player_id,b.player_name
having count(distinct b.season_year)>=3
order by best_seasons desc;


-- 15. Are there players whose performance is more suited to specific venues or conditions? (how would you present this using charts?) 

with batsman_venue as (
    select 
        v.venue_name,
        p.player_name as batsman,
        sum(bb.runs_scored) total_runs,
        count(distinct bb.match_id) matches_played,
        round(sum(bb.runs_scored)/count(distinct bb.match_id),2) avg_runs,
        row_number() over(partition by p.player_name order by sum(bb.runs_scored) desc) top_rank,
        row_number() over(partition by p.player_name order by sum(bb.runs_scored)) bottom_rank
    from ball_by_ball bb
    join matches m on m.match_id = bb.match_id
    join venue v on v.venue_id = m.venue_id
    join player p on p.player_id = bb.striker
    group by v.venue_name, p.player_name
    having count(distinct bb.match_id) > 5
)
select venue_name, batsman, avg_runs
from batsman_venue
where top_rank = 1 or bottom_rank = 1
order by batsman;




-- 01. How does the toss decision affect the result of the match? (which visualizations could be used to present your answer better) And is the impact limited to only specific venues?

select
  v.venue_name,
  td.toss_name as toss_decision,
  count(*) as total_matches,
  sum(case when m.toss_winner = m.match_winner then 1 else 0 end) as match_wins,
  round(100*sum(case when m.toss_winner = m.match_winner then 1 else 0 end)/count(*),2) as win_percentage
from matches m join venue v on v.venue_id = m.venue_id
join team t on t.team_id = m.toss_winner
join toss_decision td on td.toss_id = m.toss_decide
group by v.venue_name, td.toss_name
order by total_matches desc, win_percentage desc;

-- 02. Suggest some of the players who would be best fit for the team.

-- Top 10 Batsmen with High Average Runs
select p.Player_Name, round(sum(b.Runs_Scored) * 1.0 / count(distinct m.Match_Id), 2) as Avg_Runs_Per_Match
from ball_by_ball b
join Matches m on b.Match_Id = m.Match_Id
join Player p on b.Striker = p.Player_Id
group by p.Player_Name
having count(distinct m.Match_Id) >= 5  -- filters out players who played very few matches
order by Avg_Runs_Per_Match desc limit 10;

-- Top 10 Bowlers with Total Wickets
select p.Player_Name, count(w.Player_Out) as Total_Wickets
from ball_by_ball b
join Wicket_Taken w on b.Match_Id = w.Match_Id
and b.Over_Id = w.Over_Id
and b.Ball_Id = w.Ball_Id
and b.Innings_No = w.Innings_No
join Player p on b.Bowler = p.Player_Id
group by p.Player_Name
order by Total_Wickets desc limit 10;

with best_batsmen as (
    select
        row_number() over(order by sum(bb.runs_scored) desc,
                                 (100.0 * sum(bb.runs_scored) / count(bb.ball_id)) desc) as player_rank,
        p.player_name as batsman,
        sum(bb.runs_scored) as total_runs,
        round(100.0 * sum(bb.runs_scored) / count(bb.ball_id), 2) as strike_rate,
        count(distinct bb.match_id) as matches_played,
        round(sum(bb.runs_scored) * 1.0 / count(distinct bb.match_id), 2) as avg_runs
    from ball_by_ball bb
    join player p on bb.striker = p.player_id
    group by p.player_name
),
bowler_overs as (
    select 
        bowler, 
        sum(overs_bowled) as total_overs_bowled
    from (
        select bowler, match_id, count(distinct over_id) as overs_bowled
        from ball_by_ball
        group by bowler, match_id
    ) t
    group by bowler
),
best_bowlers as (
    select 
        row_number() over(order by count(wt.player_out) desc) as player_rank,
        p.player_name as bowler,
        count(wt.player_out) as total_wickets,
        count(distinct bb.match_id) as matches_played,
        round(count(wt.player_out) * 1.0 / count(distinct bb.match_id), 2) as avg_wickets,
        round(sum(bb.runs_scored) * 1.0 / nullif(bo.total_overs_bowled, 0), 2) as economy
    from ball_by_ball bb
    left join wicket_taken wt 
        on bb.match_id = wt.match_id 
       and bb.innings_no = wt.innings_no 
       and bb.over_id = wt.over_id 
       and bb.ball_id = wt.ball_id
    join player p on bb.bowler = p.player_id
    join bowler_overs bo on bb.bowler = bo.bowler
    group by p.player_name, bo.total_overs_bowled
),

all_rounder_candidates as (
    select 
        bat.batsman as player_name,
        bat.total_runs,
        bat.strike_rate,
        bat.avg_runs,
        bow.total_wickets,
        bow.economy,
        bow.avg_wickets
    from best_batsmen bat
    join best_bowlers bow on bat.batsman = bow.bowler
)

select *
from all_rounder_candidates
where total_runs > (select avg(total_runs) from best_batsmen)
  and total_wickets > (select avg(total_wickets) from best_bowlers)
order by total_runs desc, total_wickets desc;


-- 03. What are some of the parameters that should be focused on while selecting the players?

with recent_matches as (
    select m.match_id, s.season_year
    from matches m
    join season s on m.season_id = s.season_id
    where s.season_year >= (
        select max(season_year) - 3 from season
    )
),
batsman_stats as (
    select 
        p.player_name,
        sum(b.runs_scored) as total_runs,
        count(*) as balls_faced,
        round(sum(b.runs_scored) * 100.0 / count(*), 2) as strike_rate
    from ball_by_ball b
    join recent_matches rm on b.match_id = rm.match_id
    join player p on b.striker = p.player_id
    group by p.player_name
    having count(*) >= 40
),
bowler_stats as (
    select 
        p.player_name,
        count(*) as balls_bowled,
        count(w.player_out) as wickets,
        round(count(w.player_out) * 1.0 / count(*), 3) as wicket_per_ball
    from ball_by_ball b
    join recent_matches rm on b.match_id = rm.match_id
    join player p on b.bowler = p.player_id
    left join wicket_taken w 
        on b.match_id = w.match_id
       and b.innings_no = w.innings_no
       and b.over_id = w.over_id
       and b.ball_id = w.ball_id
    group by p.player_name
    having count(*) >= 30
)
select 
    b.player_name,
    coalesce(b.total_runs, 0) as total_runs,
    coalesce(b.strike_rate, 0) as strike_rate,
    coalesce(w.wickets, 0) as total_wickets,
    coalesce(w.wicket_per_ball, 0) as wicket_per_ball
from batsman_stats b
left join bowler_stats w on b.player_name = w.player_name
union
select 
    w.player_name,
    coalesce(b.total_runs, 0) as total_runs,
    coalesce(b.strike_rate, 0) as strike_rate,
    coalesce(w.wickets, 0) as total_wickets,
    coalesce(w.wicket_per_ball, 0) as wicket_per_ball
from bowler_stats w
left join batsman_stats b on b.player_name = w.player_name

order by strike_rate desc, total_wickets desc
limit 10;


-- 04. Which players offer versatility in their skills and can contribute effectively with both bat and ball? (can you visualize the data for the same)

select p.Player_Name, coalesce(batting.Total_Runs, 0) as Total_Runs, coalesce(bowling.Total_Wickets, 0) as Total_Wickets
from Player p
left join (select b.Striker as Player_Id, sum(b.Runs_Scored) as Total_Runs
		   from ball_by_ball b
           group by b.Striker) as batting on p.Player_Id = batting.Player_Id
left join (select b.Bowler as Player_Id, count(w.Player_Out) as Total_Wickets
           from ball_by_ball b
           join Wicket_Taken w on b.Match_Id = w.Match_Id 
                       and b.Over_Id = w.Over_Id 
                       and b.Ball_Id = w.Ball_Id 
                       and b.Innings_No = w.Innings_No
           group by b.Bowler) as bowling on p.Player_Id = bowling.Player_Id
where Total_Runs >= 300 and Total_Wickets >= 15
order by Total_Runs desc, Total_Wickets desc;

-- OR

with batting as (
    select 
        b.striker as player_id,
        sum(b.runs_scored) as total_runs,
        count(b.ball_id) as balls_faced
    from ball_by_ball b
    group by b.striker
),
bowling as (
    select
        b.bowler as player_id,
        count(*) as balls_bowled,
        count(w.player_out) as total_wickets
    from ball_by_ball b
    left join wicket_taken w 
        on b.match_id = w.match_id
       and b.innings_no = w.innings_no
       and b.over_id = w.over_id
       and b.ball_id = w.ball_id
       and w.kind_out not in ('run out','obstructing the field')
    group by b.bowler
),
all_rounders as (
    select 
        p.player_name,
        coalesce(bt.total_runs,0) as total_runs,
        coalesce(bt.balls_faced,0) as balls_faced,
        coalesce(bw.total_wickets,0) as total_wickets,
        coalesce(bw.balls_bowled,0) as balls_bowled
    from player p
    left join batting bt on p.player_id = bt.player_id
    left join bowling bw on p.player_id = bw.player_id
)
select *
from all_rounders
where total_runs >= 300
  and balls_faced >= 40
  and total_wickets >= 15
  and balls_bowled >= 30
order by total_runs desc, total_wickets desc;


-- 05. Are there players whose presence positively influences the morale and performance of the team? (justify your answer using visualization)

with match_wins_count as (
    select 
        pm.player_id,
        m.match_winner as team_id,
        count(m.match_id) as matches_won
    from matches m
    join player_match pm 
        on pm.match_id = m.match_id
       and pm.team_id = m.match_winner
    group by pm.player_id, m.match_winner
),
matches_count as (
    select
        player_id,
        team_id,
        count(match_id) as matches_played
    from player_match
    group by player_id, team_id
)
select 
    p.player_name,
    t.team_name,
    mc.matches_played,
    mwc.matches_won,
    round(100 * (mwc.matches_won / nullif(mc.matches_played, 0)), 2) as match_won_percentage
from matches_count mc
join match_wins_count mwc 
    on mc.player_id = mwc.player_id
   and mc.team_id = mwc.team_id
join player p on p.player_id = mc.player_id
join team t on t.team_id = mc.team_id
where mc.matches_played > 10
order by match_won_percentage desc;


-- 06. What would you suggest to RCB before going to the mega auction? 

with rcb_batting as (
  select
    case
      when bb.over_id between 1 and 6  then 'powerplay'
      when bb.over_id between 7 and 15 then 'middle overs'
      else 'death overs'
    end as phase,
    round(sum(bb.runs_scored) * 1.0 / count(distinct bb.match_id), 2) as avg_runs,
    round(100.0 * sum(bb.runs_scored) / count(bb.ball_id), 2) as strike_rate
  from ball_by_ball bb
  where bb.team_batting = 2
  group by phase
),
rcb_bowling as (
  select
    case
      when bb.over_id between 1 and 6  then 'powerplay'
      when bb.over_id between 7 and 15 then 'middle overs'
      else 'death overs'
    end as phase,
    count(wt.player_out) as total_wickets,
    round(count(wt.player_out) * 1.0 / nullif(count(distinct bb.match_id), 0), 2) as avg_wickets,
    round(sum(bb.runs_scored) * 1.0 / nullif(count(distinct concat(bb.match_id, '|', bb.over_id)), 0), 2) as economy
  from ball_by_ball bb
  left join wicket_taken wt
    on bb.match_id = wt.match_id
   and bb.innings_no = wt.innings_no
   and bb.over_id = wt.over_id
   and bb.ball_id = wt.ball_id
   and wt.kind_out not in ('run out', 'obstructing the field')
  where bb.team_bowling = 2
  group by phase
)

select
  b.phase,
  b.avg_runs    as batting_avg_runs,
  b.strike_rate as batting_strike_rate,
  w.avg_wickets as bowling_avg_wickets,
  w.economy     as bowling_economy
from rcb_batting b
join rcb_bowling w on b.phase = w.phase
order by case when b.phase = 'powerplay' then 1
              when b.phase = 'middle overs' then 2
              else 3 end;


-- 07. What do you think could be the factors contributing to the high-scoring matches and the impact on viewership and team strategies

select  v.venue_name, 
        round(avg(b.runs_scored), 2) as avg_runs_per_ball,
        round(sum(b.runs_scored) * 1.0 / count(distinct m.match_id), 2) as avg_total_per_match
from ball_by_ball b
join matches m on b.match_id = m.match_id
join venue v on m.venue_id = v.venue_id
group by v.venue_name
order by avg_total_per_match desc;

-- or

with venue_runs as (
    select  
        v.venue_name,
        sum(b.runs_scored) as total_runs,
        count(*) as total_balls,
        count(distinct m.match_id) as total_matches,
        sum(case when b.runs_scored = 4 then 1 else 0 end) as fours,
        sum(case when b.runs_scored = 6 then 1 else 0 end) as sixes
    from ball_by_ball b
    join matches m on b.match_id = m.match_id
    join venue v on m.venue_id = v.venue_id
    group by v.venue_name
),
venue_bowling as (
    select
        v.venue_name,
        count(w.player_out) as wickets
    from ball_by_ball b
    left join wicket_taken w
        on b.match_id = w.match_id
       and b.innings_no = w.innings_no
       and b.over_id = w.over_id
       and b.ball_id = w.ball_id
    join matches m on b.match_id = m.match_id
    join venue v on m.venue_id = v.venue_id
    group by v.venue_name
)
select
    r.venue_name,
    round(r.total_runs * 1.0 / r.total_matches, 2) as avg_runs_per_match,
    round(r.total_runs * 1.0 / r.total_balls, 3) as avg_runs_per_ball,
    r.fours,
    r.sixes,
    round(r.sixes * 1.0 / r.total_matches, 2) as avg_sixes_per_match,
    round((r.fours + r.sixes) * 1.0 / r.total_matches, 2) as avg_boundaries_per_match,
    round(r.total_balls * 1.0 / nullif((r.fours + r.sixes),0), 2) as balls_per_boundary,
    w.wickets,
    round(w.wickets * 1.0 / r.total_matches, 2) as avg_wickets_per_match
from venue_runs r
join venue_bowling w on r.venue_name = w.venue_name
order by avg_runs_per_match desc;



-- 08. Analyze the impact of home-ground advantage on team performance and identify strategies to maximize this advantage for RCB.

with rcb_matches as (
  select s.season_year, m.match_id, m.toss_decide, m.toss_winner, m.match_winner 
  from matches m
  join venue v on m.venue_id = v.venue_id 
  join city c on v.city_id = c.city_id
  left join team t1 on t1.team_id = m.team_1
  left join team t2 on t2.team_id = m.team_2
  join season s on s.season_id = m.season_id
  where c.city_name = 'bangalore' 
  and ('royal challengers bangalore' in (t1.team_name, t2.team_name))
)
select
  season_year,
  round(100.0 * sum(case when match_winner = 2 then 1 else 0 end) / count(match_id), 2) as homeground_win_percentage,  
  round(100.0 * sum(case when 
    (toss_winner = 2 and toss_decide = 1 and match_winner = 2) or 
    (toss_winner <> 2 and toss_decide = 2 and match_winner = 2) 
  then 1 else 0 end) / 
  nullif(sum(case when toss_winner = 2 and toss_decide = 1 then 1 else 0 end) + 
         sum(case when toss_winner <> 2 and toss_decide = 2 then 1 else 0 end), 0), 2) as bowl_first_win_percentage,
  
  round(100.0 * sum(case when 
    (toss_winner = 2 and toss_decide = 2 and match_winner = 2) or 
    (toss_winner <> 2 and toss_decide = 1 and match_winner = 2) 
  then 1 else 0 end) / 
  nullif(sum(case when toss_winner = 2 and toss_decide = 2 then 1 else 0 end) + 
         sum(case when toss_winner <> 2 and toss_decide = 1 then 1 else 0 end), 0), 2) as bat_first_win_percentage
from rcb_matches
group by season_year;


-- or

with rcb_matches as (
    select 
        s.season_year, m.match_id, m.toss_decide, m.toss_winner, m.match_winner,
        m.team_1, m.team_2
    from matches m
    join venue v on m.venue_id = v.venue_id 
    join city c on v.city_id = c.city_id
    join season s on s.season_id = m.season_id
    where c.city_name = 'bangalore'
      and 2 in (m.team_1, m.team_2)    -- RCB team_id = 2
)
select
    season_year,
    -- 1. Home win percentage
    round(100.0 * sum(case when match_winner = 2 then 1 else 0 end) 
        / count(match_id), 2) as home_win_percentage,

    -- 2. Bowl-first win %
    round(100.0 * sum(case 
        when ((toss_winner = 2 and toss_decide = 1) or 
              (toss_winner <> 2 and toss_decide = 2)) 
             and match_winner = 2 then 1 else 0 end)
        / nullif(
            sum(case when (toss_winner = 2 and toss_decide = 1) or 
                           (toss_winner <> 2 and toss_decide = 2)
                then 1 else 0 end), 0), 2) as bowl_first_win_percentage,

    -- 3. Bat-first win %
    round(100.0 * sum(case 
        when ((toss_winner = 2 and toss_decide = 2) or 
              (toss_winner <> 2 and toss_decide = 1)) 
             and match_winner = 2 then 1 else 0 end)
        / nullif(
            sum(case when (toss_winner = 2 and toss_decide = 2) or 
                           (toss_winner <> 2 and toss_decide = 1)
                then 1 else 0 end), 0), 2) as bat_first_win_percentage
from rcb_matches
group by season_year
order by season_year;


-- 09. Come up with a visual and analytical analysis of the RCB's past season's performance and potential reasons for them not winning a trophy.

-- Win percentage in each season
select s.season_year, count(m.match_id) as matches_played, 
sum(case when m.match_winner = t.team_id then 1 else 0 end) as matches_won,
round(sum(case when m.match_winner = t.team_id then 1 else 0 end) * 100.0 / count(m.match_id), 2) as win_percentage
from matches m
join season s on m.season_id = s.season_id
join team t on t.team_name = 'Royal Challengers Bangalore'
where m.team_1 = t.team_id or m.team_2 = t.team_id
group by s.season_year
order by s.season_year;

-- Batting consistency (average runs per match)
select p.player_name, round(sum(b.runs_scored) * 1.0 / count(distinct m.match_id), 2) as avg_runs
from ball_by_ball b
join matches m on b.match_id = m.match_id
join player p on b.striker = p.player_id
where b.team_batting = 2
group by p.player_name                                                 
having count(distinct m.match_id) >= 5
order by avg_runs desc;

-- Bowling performance (economy rate)
select p.player_name, round(sum(b.runs_scored) * 6.0 / count(*), 2) as economy_rate
from ball_by_ball b
join player p on b.bowler = p.player_id                                   
where b.bowler in (select distinct b1.bowler
                   from ball_by_ball b1
                   where b1.team_bowling = 2)
group by p.player_name
having count(*) >= 30
order by economy_rate asc;


-- or

-- 1️ Season-wise win percentage for RCB
with rcb_team as (
    select team_id 
    from team 
    where team_name = 'Royal Challengers Bangalore'
),
rcb_matches as (
    select 
        m.match_id, m.match_winner, s.season_year,
        (case when m.match_winner = r.team_id then 1 else 0 end) as win_flag
    from matches m
    join season s on m.season_id = s.season_id
    join rcb_team r on r.team_id in (m.team_1, m.team_2)
)
select 
    season_year,
    count(match_id) as matches_played,
    sum(win_flag) as matches_won,
    round(sum(win_flag) * 100.0 / count(match_id), 2) as win_percentage
from rcb_matches
group by season_year
order by season_year;


-- 2️ Batting consistency (average runs per match)
with rcb_batting as (
    select 
        p.player_name,
        sum(b.runs_scored) as total_runs,
        count(distinct b.match_id) as matches_played
    from ball_by_ball b
    join rcb_team r on b.team_batting = r.team_id
    join player p on b.striker = p.player_id
    group by p.player_name
)
select
    player_name,
    round(total_runs * 1.0 / matches_played, 2) as avg_runs_per_match
from rcb_batting
where matches_played >= 5
order by avg_runs_per_match desc;


-- 3 Bowling performance (Economy Rate)
with rcb_bowlers as (
    select distinct bowler as player_id
    from ball_by_ball
    where team_bowling = (select team_id from team where team_name = 'Royal Challengers Bangalore')
),
bowling_stats as (
    select 
        p.player_name,
        sum(b.runs_scored) as runs_conceded,
        count(*) as balls_bowled
    from ball_by_ball b
    join rcb_bowlers rb on b.bowler = rb.player_id
    join player p on p.player_id = b.bowler
    group by p.player_name
)
select
    player_name,
    round((runs_conceded * 6.0) / balls_bowled, 2) as economy_rate
from bowling_stats
where balls_bowled >= 30
order by economy_rate asc;

-- or


with rcb_team as (
  select team_id
  from team
  where team_name = 'Royal Challengers Bangalore'
),
-- season stats
rcb_matches as (
  select
    m.match_id,
    m.match_winner,
    s.season_year,
    case when m.match_winner = r.team_id then 1 else 0 end as win_flag
  from matches m
  join season s on m.season_id = s.season_id
  join rcb_team r on r.team_id in (m.team_1, m.team_2)
),
season_stats as (
  select
    'Season Win %' as metric_type,
    concat(season_year) as name,
    concat(count(match_id)) as metric_1,
    concat(sum(win_flag))   as metric_2,
    concat(round(sum(win_flag) * 100.0 / nullif(count(match_id),0), 2)) as metric_3
  from rcb_matches
  group by season_year
),
-- batting consistency
rcb_batting as (
  select
    p.player_name,
    sum(b.runs_scored) as total_runs,
    count(distinct b.match_id) as matches_played
  from ball_by_ball b
  join rcb_team r on b.team_batting = r.team_id
  join player p on b.striker = p.player_id
  group by p.player_name
),
batting_stats as (
  select
    'Batting Consistency' as metric_type,
    player_name as name,
    concat(total_runs) as metric_1,
    concat(matches_played) as metric_2,
    concat(round(total_runs * 1.0 / nullif(matches_played,0), 2)) as metric_3
  from rcb_batting
  where matches_played >= 5
),
-- bowling economy
rcb_bowlers as (
  select distinct bowler as player_id
  from ball_by_ball
  where team_bowling = (select team_id from rcb_team)
),

bowling_stats as (
  select
    p.player_name,
    sum(b.runs_scored) as runs_conceded,
    count(*) as balls_bowled
  from ball_by_ball b
  join rcb_bowlers rb on b.bowler = rb.player_id
  join player p on p.player_id = b.bowler
  group by p.player_name
),
bowling_output as (
  select
    'Bowling Economy' as metric_type,
    player_name as name,
    concat(runs_conceded) as metric_1,
    concat(balls_bowled) as metric_2,
    concat(round((runs_conceded * 6.0) / nullif(balls_bowled,0), 2)) as metric_3
  from bowling_stats
  where balls_bowled >= 30
)
select * from season_stats
union all
select * from batting_stats
union all
select * from bowling_output
order by metric_type, name;


-- 10. How would you approach this problem, if the objective and subjective questions weren't given?


-- 11. In the "Match" table, some entries in the "Opponent_Team" column are incorrectly spelled as "Delhi_Capitals" instead of "Delhi_Daredevils". Write an SQL query to replace all occurrences of "Delhi_Capitals" with "Delhi_Daredevils".

update Matches
set Opponent_Team = 'Delhi_Daredevils'                   
where Opponent_Team = 'Delhi_Capitals';
